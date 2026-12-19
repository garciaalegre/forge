import Foundation
import Observation
import SwiftData

/// Construcción del ModelContainer y siembra de datos iniciales.
enum AppContainer {
    /// Abre (o crea) la base de datos de SwiftData.
    ///
    /// The store lives in Application Support under SwiftData's default name, with the iOS default
    /// file protection (complete until first user authentication). This is intentional: GPS recording
    /// and the workout Live Activity buttons write while the phone is locked. Do not change the store
    /// location or name without a migration, or existing users lose their data.
    static func makeModelContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(ForgeSchema.models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// Crea el perfil y la biblioteca de ejercicios si todavía no existen. Es idempotente.
    static func seedIfNeeded(in context: ModelContext) throws {
        if try context.fetchCount(FetchDescriptor<UserProfile>()) == 0 {
            context.insert(UserProfile())
        }
        if try context.fetchCount(FetchDescriptor<Exercise>()) == 0 {
            for template in ExerciseSeed.exercises {
                context.insert(Exercise(name: template.name, muscle: template.muscle, equipment: template.equipment))
            }
        }
        try context.save()
    }
}

/// Servicios compartidos de la app, inyectados en el environment.
@Observable
final class AppServices {
    let healthKit: HealthKitService
    let foodAnalyzers: FoodAnalyzerRegistry
    let notifications: NotificationService
    /// Entreno en curso: fuente de verdad para la vista, las notificaciones de descanso y la Live Activity.
    let workoutLive: WorkoutLiveController

    init(
        healthKit: HealthKitService = HealthKitService(),
        foodAnalyzers: FoodAnalyzerRegistry = FoodAnalyzerRegistry(),
        notifications: NotificationService = NotificationService()
    ) {
        self.healthKit = healthKit
        self.foodAnalyzers = foodAnalyzers
        self.notifications = notifications
        self.workoutLive = WorkoutLiveController(notifications: notifications)
    }
}
