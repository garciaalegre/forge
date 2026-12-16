import Foundation

/// Validación de nutrición, despensa, compra, cardio, pesajes y sueño.
extension ForgeValidator {
    func foodEntry(_ dto: FoodEntryDTO, _ path: String) -> PlanFoodEntry? {
        let name = requiredText(dto.name, "\(path).name")
        let date = requiredDate(dto.date, "\(path).date")
        let meal = mealType(dto.meal, "\(path).meal") ?? .snack
        let source = foodSource(dto.source, "\(path).source") ?? .manual
        let recipe = text(dto.recipe)
        guard let name, let date else { return nil }
        return PlanFoodEntry(
            date: date,
            meal: meal,
            name: name,
            servingDescription: text(dto.servingDescription),
            kcal: number(dto.kcal, "\(path).kcal", 0...100_000, default: 0),
            proteinG: number(dto.proteinG, "\(path).proteinG", 0...10_000, default: 0),
            carbsG: number(dto.carbsG, "\(path).carbsG", 0...10_000, default: 0),
            fatG: number(dto.fatG, "\(path).fatG", 0...10_000, default: 0),
            source: source,
            notes: text(dto.notes),
            recipeName: recipe.isEmpty ? nil : recipe
        )
    }

    func pantryItem(_ dto: PantryDTO, _ path: String) -> PlanPantryItem? {
        let name = requiredText(dto.name, "\(path).name")
        let unit = text(dto.unit)
        let category = pantryCategory(dto.category, "\(path).category") ?? .other
        guard let name else { return nil }
        return PlanPantryItem(
            name: name,
            quantity: number(dto.quantity, "\(path).quantity", 0...1_000_000, default: 0),
            unit: unit.isEmpty ? "ud" : unit,
            category: category,
            expiresAt: dto.expiresAt,
            minimumQuantity: optionalNumber(dto.minimumQuantity, "\(path).minimumQuantity", 0...1_000_000),
            notes: text(dto.notes)
        )
    }

    func mealEntry(_ dto: MealPlanDTO, _ path: String) -> PlanMealEntry? {
        let date = requiredDate(dto.date, "\(path).date")
        let meal = mealType(dto.meal, "\(path).meal") ?? .lunch
        let recipe = text(dto.recipe)
        let custom = text(dto.customName)
        if recipe.isEmpty && custom.isEmpty {
            error(path, "indica \"recipe\" (nombre de una receta) o \"customName\" (texto libre)")
        }
        guard let date else { return nil }
        return PlanMealEntry(
            date: date,
            meal: meal,
            recipeName: recipe.isEmpty ? nil : recipe,
            customName: custom,
            servings: number(dto.servings, "\(path).servings", 0.25...100, default: 1),
            notes: text(dto.notes),
            isLogged: dto.isLogged ?? false
        )
    }

    func shoppingItem(_ dto: ShoppingDTO, _ path: String) -> PlanShoppingItem? {
        let name = requiredText(dto.name, "\(path).name")
        let unit = text(dto.unit)
        let category = pantryCategory(dto.category, "\(path).category") ?? .other
        let source = shoppingSource(dto.source, "\(path).source") ?? .manual
        guard let name else { return nil }
        return PlanShoppingItem(
            name: name,
            quantity: number(dto.quantity, "\(path).quantity", 0...1_000_000, default: 1),
            unit: unit.isEmpty ? "ud" : unit,
            category: category,
            isChecked: dto.isChecked ?? false,
            source: source,
            notes: text(dto.notes)
        )
    }

    func cardioSession(_ dto: CardioDTO, _ path: String) -> PlanCardio? {
        let kind = cardioKind(dto.kind, "\(path).kind") ?? .run
        let start = requiredDate(dto.startedAt, "\(path).startedAt")
        let route = list(dto.route, "\(path).route", routePoint)
        let name = text(dto.name)
        guard let start else { return nil }
        return PlanCardio(
            kind: kind,
            name: name.isEmpty ? kind.title : name,
            startedAt: start,
            durationSeconds: number(dto.durationSeconds, "\(path).durationSeconds", 0...864_000, default: 0),
            distanceMeters: number(dto.distanceMeters, "\(path).distanceMeters", 0...10_000_000, default: 0),
            elevationGainMeters: number(dto.elevationGainMeters, "\(path).elevationGainMeters", 0...100_000, default: 0),
            kcal: number(dto.kcal, "\(path).kcal", 0...100_000, default: 0),
            avgHeartRate: optionalNumber(dto.avgHeartRate, "\(path).avgHeartRate", 30...250),
            notes: text(dto.notes),
            route: route
        )
    }

    func routePoint(_ dto: RoutePointDTO, _ path: String) -> RoutePoint? {
        let latitude = requiredNumber(dto.lat, "\(path).lat", -90...90)
        let longitude = requiredNumber(dto.lon, "\(path).lon", -180...180)
        let time = requiredDate(dto.t, "\(path).t")
        guard let latitude, let longitude, let time else { return nil }
        return RoutePoint(latitude: latitude, longitude: longitude, altitude: dto.alt ?? 0, timestamp: time)
    }

    func bodyMeasurement(_ dto: BodyMeasurementDTO, _ path: String) -> PlanBodyMeasurement? {
        let date = requiredDate(dto.date, "\(path).date")
        let weight = requiredNumber(dto.weightKg, "\(path).weightKg", 1...500)
        guard let date, let weight else { return nil }
        return PlanBodyMeasurement(
            date: date,
            weightKg: weight,
            bodyFatPercent: optionalNumber(dto.bodyFatPercent, "\(path).bodyFatPercent", 1...70),
            notes: text(dto.notes)
        )
    }

    func sleepSession(_ dto: SleepDTO, _ path: String) -> PlanSleep? {
        let bedtime = requiredDate(dto.bedtime, "\(path).bedtime")
        let wakeTime = requiredDate(dto.wakeTime, "\(path).wakeTime")
        if let bedtime, let wakeTime, wakeTime <= bedtime {
            error("\(path).wakeTime", "debe ser posterior a bedtime")
        }
        let quality = integer(dto.quality, "\(path).quality", 0...5, default: 0)
        let awakenings = integer(dto.awakenings, "\(path).awakenings", 0...50, default: 0)
        let source = sleepSource(dto.source, "\(path).source") ?? .manual
        let sampleID = text(dto.healthSampleID)
        guard let bedtime, let wakeTime else { return nil }
        return PlanSleep(
            bedtime: bedtime,
            wakeTime: wakeTime,
            quality: quality,
            awakenings: awakenings,
            notes: text(dto.notes),
            source: source,
            healthSampleID: sampleID.isEmpty ? nil : sampleID
        )
    }

    // MARK: Enums de la vida diaria

    func mealType(_ value: String?, _ path: String) -> MealType? {
        choice(MealType.self, value, path) { [$0.rawValue, $0.title] }
    }

    func foodSource(_ value: String?, _ path: String) -> FoodSource? {
        choice(FoodSource.self, value, path) { [$0.rawValue, $0.title] }
    }

    func pantryCategory(_ value: String?, _ path: String) -> PantryCategory? {
        choice(PantryCategory.self, value, path) { [$0.rawValue, $0.title] }
    }

    func shoppingSource(_ value: String?, _ path: String) -> ShoppingSource? {
        choice(ShoppingSource.self, value, path) { [$0.rawValue, $0.title] }
    }

    func cardioKind(_ value: String?, _ path: String) -> CardioKind? {
        choice(CardioKind.self, value, path) { [$0.rawValue, $0.title] }
    }

    func sleepSource(_ value: String?, _ path: String) -> SleepSource? {
        choice(SleepSource.self, value, path) { [$0.rawValue, $0.title] }
    }
}
