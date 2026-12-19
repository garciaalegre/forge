import Foundation
import HealthKit
import Observation

/// Puente con Apple Salud. Si HealthKit no está disponible (p. ej. iPad o simulador sin datos),
/// los métodos no hacen nada o devuelven nil.
@Observable
final class HealthKitService {
    @ObservationIgnored private let store = HKHealthStore()

    /// False while the integration is behind `FeatureFlags.appleHealth`: every method then behaves
    /// as if Health were unavailable, so no screen reaches HealthKit.
    let isEnabled: Bool

    init(isEnabled: Bool = FeatureFlags.appleHealth) {
        self.isEnabled = isEnabled
    }

    private static let readTypes: Set<HKObjectType> = [
        HKQuantityType(.bodyMass),
        HKQuantityType(.activeEnergyBurned),
        HKQuantityType(.heartRate),
        HKQuantityType(.stepCount),
        HKObjectType.workoutType(),
        HKCategoryType(.sleepAnalysis),
    ]

    private static let writeTypes: Set<HKSampleType> = [
        HKQuantityType(.bodyMass),
        HKQuantityType(.dietaryEnergyConsumed),
        HKQuantityType(.dietaryProtein),
        HKQuantityType(.dietaryCarbohydrates),
        HKQuantityType(.dietaryFatTotal),
        HKQuantityType(.activeEnergyBurned),
        HKQuantityType(.distanceWalkingRunning),
        HKObjectType.workoutType(),
        HKCategoryType(.sleepAnalysis),
    ]

    var isAvailable: Bool {
        isEnabled && HKHealthStore.isHealthDataAvailable()
    }

    /// Solo pedir autorización desde Ajustes > "Conectar con Salud". Nunca desde un guardado.
    func requestAuthorization() async throws {
        guard isAvailable else { return }
        try await store.requestAuthorization(toShare: Self.writeTypes, read: Self.readTypes)
    }

    /// Indica si Forge puede escribir este tipo (autorización ya concedida). No pide permisos.
    func canWrite(_ type: HKSampleType) -> Bool {
        isAvailable && store.authorizationStatus(for: type) == .sharingAuthorized
    }

    /// Permisos de escritura necesarios para guardar un entreno.
    var isWorkoutWriteAuthorized: Bool {
        canWrite(HKObjectType.workoutType()) && canWrite(HKQuantityType(.activeEnergyBurned))
    }

    /// Permiso de escritura de peso concedido (para avisar en el formulario de pesajes).
    var isWeightWriteAuthorized: Bool {
        canWrite(HKQuantityType(.bodyMass))
    }

    /// Permiso de escritura de sueño concedido (para avisar en el formulario de noches).
    var isSleepWriteAuthorized: Bool {
        canWrite(HKCategoryType(.sleepAnalysis))
    }

    /// Último peso registrado en kg, o nil si no hay datos o Salud no está disponible.
    func latestWeightKg() async throws -> Double? {
        guard isAvailable else { return nil }
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.bodyMass))],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )
        let samples = try await descriptor.result(for: store)
        return samples.first?.quantity.doubleValue(for: .gramUnit(with: .kilo))
    }

    func saveWeight(kg: Double, date: Date) async throws {
        guard canWrite(HKQuantityType(.bodyMass)) else { return }
        let sample = HKQuantitySample(
            type: HKQuantityType(.bodyMass),
            quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg),
            start: date,
            end: date
        )
        try await store.save(sample)
    }

    func saveNutrition(kcal: Double, protein: Double, carbs: Double, fat: Double, date: Date) async throws {
        let nutritionTypes: [HKSampleType] = [
            HKQuantityType(.dietaryEnergyConsumed),
            HKQuantityType(.dietaryProtein),
            HKQuantityType(.dietaryCarbohydrates),
            HKQuantityType(.dietaryFatTotal),
        ]
        guard nutritionTypes.allSatisfy(canWrite) else { return }
        let samples: [HKQuantitySample] = [
            HKQuantitySample(
                type: HKQuantityType(.dietaryEnergyConsumed),
                quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kcal),
                start: date, end: date
            ),
            HKQuantitySample(
                type: HKQuantityType(.dietaryProtein),
                quantity: HKQuantity(unit: .gram(), doubleValue: protein),
                start: date, end: date
            ),
            HKQuantitySample(
                type: HKQuantityType(.dietaryCarbohydrates),
                quantity: HKQuantity(unit: .gram(), doubleValue: carbs),
                start: date, end: date
            ),
            HKQuantitySample(
                type: HKQuantityType(.dietaryFatTotal),
                quantity: HKQuantity(unit: .gram(), doubleValue: fat),
                start: date, end: date
            ),
        ]
        try await store.save(samples)
    }

    /// Guarda un entreno con HKWorkoutBuilder, con sus calorías y distancia asociadas.
    @discardableResult
    func saveWorkout(
        activityType: HKWorkoutActivityType,
        start: Date,
        end: Date,
        kcal: Double,
        distanceMeters: Double
    ) async throws -> HKWorkout? {
        guard isWorkoutWriteAuthorized, distanceMeters <= 0 || canWrite(HKQuantityType(.distanceWalkingRunning)) else {
            return nil
        }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activityType
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())

        try await builder.beginCollection(at: start)

        var samples: [HKSample] = [
            HKQuantitySample(
                type: HKQuantityType(.activeEnergyBurned),
                quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kcal),
                start: start, end: end
            ),
        ]
        if distanceMeters > 0 {
            samples.append(
                HKQuantitySample(
                    type: HKQuantityType(.distanceWalkingRunning),
                    quantity: HKQuantity(unit: .meter(), doubleValue: distanceMeters),
                    start: start, end: end
                )
            )
        }
        try await builder.addSamples(samples)
        try await builder.endCollection(at: end)
        return try await builder.finishWorkout()
    }

    /// Noches de sueño desde `start`, agrupadas por `SleepHealthGrouping`. Vacío si Salud no está disponible.
    func fetchSleepNights(since start: Date) async throws -> [HealthSleepNight] {
        guard isAvailable else { return [] }
        let descriptor = HKSampleQueryDescriptor(
            predicates: [
                .categorySample(
                    type: HKCategoryType(.sleepAnalysis),
                    predicate: HKQuery.predicateForSamples(withStart: start, end: .now)
                ),
            ],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples = try await descriptor.result(for: store)
        let mapped: [HealthSleepSample] = samples.compactMap { sample in
            guard let value = HKCategoryValueSleepAnalysis(rawValue: sample.value) else { return nil }
            let stage: HealthSleepSample.Stage
            switch value {
            case .inBed:
                stage = .inBed
            case .asleepUnspecified, .asleepCore, .asleepDeep, .asleepREM:
                stage = .asleep
            default:
                return nil
            }
            return HealthSleepSample(id: sample.uuid.uuidString, start: sample.startDate, end: sample.endDate, stage: stage)
        }
        return SleepHealthGrouping.nights(from: mapped)
    }

    /// Escribe una noche creada en Forge como sueño sin fases. No pide permisos: si no está concedido, no hace nada.
    func saveSleep(bedtime: Date, wakeTime: Date) async throws {
        guard canWrite(HKCategoryType(.sleepAnalysis)) else { return }
        let sample = HKCategorySample(
            type: HKCategoryType(.sleepAnalysis),
            value: HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
            start: bedtime,
            end: wakeTime
        )
        try await store.save(sample)
    }

    /// Kilocalorías activas acumuladas desde el inicio del día.
    func activeEnergyToday() async throws -> Double? {
        guard isAvailable else { return nil }
        let total = try await todaySum(for: HKQuantityType(.activeEnergyBurned), unit: .kilocalorie())
        return total
    }

    /// Pasos acumulados desde el inicio del día.
    func stepsToday() async throws -> Double? {
        guard isAvailable else { return nil }
        return try await todaySum(for: HKQuantityType(.stepCount), unit: .count())
    }

    private func todaySum(for type: HKQuantityType, unit: HKUnit) async throws -> Double? {
        let now = Date.now
        let startOfDay = Calendar.current.startOfDay(for: now)
        let predicate = HKSamplePredicate.quantitySample(
            type: type,
            predicate: HKQuery.predicateForSamples(withStart: startOfDay, end: now)
        )
        let descriptor = HKStatisticsQueryDescriptor(predicate: predicate, options: .cumulativeSum)
        let statistics = try await descriptor.result(for: store)
        return statistics?.sumQuantity()?.doubleValue(for: unit)
    }
}
