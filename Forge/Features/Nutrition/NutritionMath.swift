import Foundation

/// Macros y kilocalorías acumuladas. Unidades base: kcal y gramos.
struct MacroTotals: Equatable {
    var kcal: Double = 0
    var proteinG: Double = 0
    var carbsG: Double = 0
    var fatG: Double = 0

    static let zero = MacroTotals()

    static func + (lhs: MacroTotals, rhs: MacroTotals) -> MacroTotals {
        MacroTotals(
            kcal: lhs.kcal + rhs.kcal,
            proteinG: lhs.proteinG + rhs.proteinG,
            carbsG: lhs.carbsG + rhs.carbsG,
            fatG: lhs.fatG + rhs.fatG
        )
    }

    func scaled(by factor: Double) -> MacroTotals {
        MacroTotals(
            kcal: kcal * factor,
            proteinG: proteinG * factor,
            carbsG: carbsG * factor,
            fatG: fatG * factor
        )
    }
}

/// Registro de comida reducido a valores. Los cálculos no dependen de SwiftData.
struct NutritionLog: Equatable {
    var date: Date
    var meal: MealType
    var totals: MacroTotals
}

extension NutritionLog {
    init(entry: FoodEntry) {
        self.init(
            date: entry.date,
            meal: entry.meal,
            totals: MacroTotals(
                kcal: entry.kcal,
                proteinG: entry.proteinG,
                carbsG: entry.carbsG,
                fatG: entry.fatG
            )
        )
    }
}

/// Objetivos diarios. Si todavía no hay perfil, usa los valores por defecto de `UserProfile`.
struct NutritionGoals: Equatable {
    var kcal: Double = 2200
    var proteinG: Double = 150
    var carbsG: Double = 230
    var fatG: Double = 70
}

extension NutritionGoals {
    init(profile: UserProfile?) {
        guard let profile else {
            self.init()
            return
        }
        self.init(
            kcal: profile.calorieGoal,
            proteinG: profile.proteinGoal,
            carbsG: profile.carbsGoal,
            fatG: profile.fatGoal
        )
    }
}

/// Comidas de un mismo tipo, en el orden de `MealType.allCases`.
struct MealGroup<Item> {
    let meal: MealType
    let items: [Item]
}

/// Totales de un día concreto (inicio del día).
struct DailyTotals: Identifiable, Equatable {
    let day: Date
    let totals: MacroTotals

    var id: Date { day }
    var isLogged: Bool { totals.kcal > 0 }
}

/// Cálculos de nutrición sin UI. Funciones puras, testeadas en NutritionMathTests.
enum NutritionMath {

    // MARK: Energía y macros

    /// Atwater: 4 kcal por gramo de proteína y de hidratos, 9 por gramo de grasa.
    static func kcalFromMacros(proteinG: Double, carbsG: Double, fatG: Double) -> Double {
        proteinG * 4 + carbsG * 4 + fatG * 9
    }

    /// kcal calculadas desde macros cuando no cuadran con la kcal introducida.
    /// Tolerancia: 20 kcal o el 10 % del valor calculado, lo que sea mayor. Nil si cuadra o si no hay macros.
    static func kcalSuggestion(for totals: MacroTotals) -> Double? {
        let computed = kcalFromMacros(proteinG: totals.proteinG, carbsG: totals.carbsG, fatG: totals.fatG)
        guard computed > 0 else { return nil }
        let difference = abs(totals.kcal - computed)
        return difference > max(20, computed * 0.1) ? computed : nil
    }

    static func total(_ logs: [NutritionLog]) -> MacroTotals {
        logs.reduce(into: MacroTotals.zero) { $0 = $0 + $1.totals }
    }

    /// Objetivo menos consumido. Negativo cuando se supera el objetivo.
    static func remainingKcal(goal: Double, consumed: Double) -> Double {
        goal - consumed
    }

    /// Estado del consumo frente al objetivo, para colorear el anillo.
    enum KcalStatus: Equatable {
        case underGoal
        /// Superado hasta un 10 %.
        case slightlyOver
        /// Superado más de un 10 %.
        case over
    }

    static func kcalStatus(consumed: Double, goal: Double) -> KcalStatus {
        guard goal > 0, consumed > goal else { return .underGoal }
        return consumed <= goal * 1.1 ? .slightlyOver : .over
    }

    /// Fracción consumida del objetivo (sin tope; el anillo se encarga de limitarla).
    static func progress(consumed: Double, goal: Double) -> Double {
        goal > 0 ? consumed / goal : 0
    }

    // MARK: Agrupación

    /// Agrupa por tipo de comida, omitiendo los tipos vacíos.
    static func groupedByMeal<Item>(_ items: [Item], meal: (Item) -> MealType) -> [MealGroup<Item>] {
        MealType.allCases.compactMap { type in
            let matching = items.filter { meal($0) == type }
            return matching.isEmpty ? nil : MealGroup(meal: type, items: matching)
        }
    }

    /// Tipo de comida sugerido según la hora local.
    static func defaultMeal(forHour hour: Int) -> MealType {
        switch hour {
        case 5..<11: .breakfast
        case 11..<16: .lunch
        case 16..<19: .snack
        default: .dinner
        }
    }

    // MARK: Fechas

    /// Intervalo [inicio del día, inicio del día siguiente) que contiene la fecha.
    static func dayInterval(containing date: Date, calendar: Calendar = .current) -> Range<Date> {
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return start..<end
    }

    /// Los `count` días que terminan en `date`, en orden ascendente y a inicio de día.
    static func lastDays(endingOn date: Date, count: Int, calendar: Calendar = .current) -> [Date] {
        let end = calendar.startOfDay(for: date)
        return (0..<count).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: end) }
    }

    static func dailyTotals(_ logs: [NutritionLog], days: [Date], calendar: Calendar = .current) -> [DailyTotals] {
        days.map { day in
            let matching = logs.filter { calendar.isDate($0.date, inSameDayAs: day) }
            return DailyTotals(day: day, totals: total(matching))
        }
    }

    /// Media de cada macro sobre los días con registros. Ignora los días vacíos.
    static func averageOverLoggedDays(_ days: [DailyTotals]) -> MacroTotals {
        let logged = days.filter(\.isLogged)
        guard !logged.isEmpty else { return .zero }
        let sum = logged.reduce(into: MacroTotals.zero) { $0 = $0 + $1.totals }
        return sum.scaled(by: 1 / Double(logged.count))
    }

    /// Lunes (o el primer día de semana del calendario) de la semana que contiene la fecha.
    static func weekStart(of date: Date, calendar: Calendar = .current) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    /// Fecha del día indicado con la hora de `time`.
    static func combine(day: Date, timeOf time: Date, calendar: Calendar = .current) -> Date {
        let dayStart = calendar.startOfDay(for: day)
        let components = calendar.dateComponents([.hour, .minute, .second], from: time)
        return calendar.date(byAdding: components, to: dayStart) ?? dayStart
    }

    // MARK: Recetas

    /// Macros de una receta para N raciones (N puede ser fraccionario, p. ej. 0,5).
    static func scaledRecipe(perServing: MacroTotals, portions: Double) -> MacroTotals {
        perServing.scaled(by: portions)
    }

    /// Redondea al medio y limita entre 0,5 y 20 raciones.
    static func clampedPortions(_ value: Double) -> Double {
        guard value.isFinite else { return 1 }
        return min(max((value * 2).rounded() / 2, 0.5), 20)
    }
}
