import Foundation
import SwiftData
import Testing
@testable import Forge

/// Contenido de Docs/examples/rutina-ejemplo.json, copiado tal cual.
private let routineExampleJSON = """
{
  "format": "forge",
  "version": 1,
  "routines": [
    {
      "name": "Empuje",
      "weekday": 1,
      "notes": "Pecho, hombros y tríceps",
      "exercises": [
        { "name": "Press de banca", "sets": 4, "repsMin": 6, "repsMax": 8, "restSeconds": 120 },
        { "name": "Press militar con barra", "sets": 3, "repsMin": 8, "repsMax": 10, "restSeconds": 90 },
        { "name": "Elevaciones laterales", "sets": 3, "repsMin": 12, "repsMax": 15, "restSeconds": 60 },
        { "name": "Extensión de tríceps en polea", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 60 }
      ]
    },
    {
      "name": "Tirón",
      "weekday": 2,
      "notes": "Espalda y bíceps",
      "exercises": [
        { "name": "Dominadas", "sets": 4, "repsMin": 6, "repsMax": 10, "restSeconds": 120 },
        { "name": "Remo con barra", "sets": 4, "repsMin": 8, "repsMax": 10, "restSeconds": 90 },
        { "name": "Jalón al pecho", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 75 },
        { "name": "Curl con barra", "sets": 3, "repsMin": 8, "repsMax": 12, "restSeconds": 60 }
      ]
    },
    {
      "name": "Piernas",
      "weekday": 4,
      "notes": "Cuádriceps, isquios y glúteos",
      "exercises": [
        { "name": "Sentadilla con barra", "sets": 4, "repsMin": 6, "repsMax": 8, "restSeconds": 150 },
        { "name": "Peso muerto rumano", "sets": 3, "repsMin": 8, "repsMax": 10, "restSeconds": 120 },
        { "name": "Prensa de piernas", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 90 },
        { "name": "Curl femoral tumbado", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 60 }
      ]
    },
    {
      "name": "Brazos y hombros",
      "weekday": 5,
      "notes": "Trabajo de accesorios",
      "exercises": [
        { "name": "Curl martillo", "sets": 3, "repsMin": 10, "repsMax": 12, "restSeconds": 60 },
        { "name": "Press francés", "sets": 3, "repsMin": 8, "repsMax": 10, "restSeconds": 75 },
        { "name": "Elevaciones laterales", "sets": 3, "repsMin": 12, "repsMax": 15, "restSeconds": 45 },
        { "name": "Plancha", "sets": 3, "repsMin": 30, "repsMax": 60, "restSeconds": 60 }
      ]
    }
  ]
}
"""

/// Contenido de Docs/examples/plan-comidas-ejemplo.json, copiado tal cual.
private let mealPlanExampleJSON = """
{
  "format": "forge",
  "version": 1,
  "recipes": [
    {
      "name": "Bowl de pollo y quinoa",
      "summary": "Bowl alto en proteína para la semana.",
      "servings": 2,
      "prepMinutes": 25,
      "kcalPerServing": 480,
      "proteinPerServing": 38,
      "carbsPerServing": 50,
      "fatPerServing": 12,
      "ingredients": [
        { "name": "Pechuga de pollo", "quantity": "300 g", "amount": 300, "unit": "g" },
        { "name": "Quinoa cocida", "quantity": "160 g", "amount": 160, "unit": "g" },
        { "name": "Pepino", "quantity": "1 unidad", "amount": 1, "unit": "ud" },
        { "name": "Aguacate", "quantity": "1/2 unidad", "amount": 0.5, "unit": "ud" }
      ],
      "steps": ["Cuece la quinoa.", "Saltea el pollo con especias.", "Monta el bowl con verduras."],
      "isFavorite": true
    },
    {
      "name": "Revuelto de espinacas",
      "summary": "Cena ligera de diez minutos.",
      "servings": 1,
      "prepMinutes": 10,
      "kcalPerServing": 320,
      "proteinPerServing": 24,
      "carbsPerServing": 6,
      "fatPerServing": 22,
      "ingredients": [
        { "name": "Huevos", "quantity": "3 unidades", "amount": 3, "unit": "ud" },
        { "name": "Espinacas frescas", "quantity": "100 g", "amount": 100, "unit": "g" },
        { "name": "Queso fresco", "quantity": "30 g", "amount": 30, "unit": "g" }
      ],
      "steps": ["Saltea las espinacas.", "Añade los huevos batidos y remueve a fuego suave."]
    }
  ],
  "mealPlan": [
    { "date": "2026-12-21", "meal": "lunch", "recipe": "Bowl de pollo y quinoa", "servings": 2 },
    { "date": "2026-12-21", "meal": "breakfast", "customName": "Overnight oats", "servings": 1 },
    { "date": "2026-12-21", "meal": "snack", "customName": "Yogur griego con fruta" },
    { "date": "2026-12-22", "meal": "dinner", "recipe": "Revuelto de espinacas", "notes": "Cena ligera" },
    { "date": "2026-12-22", "meal": "lunch", "recipe": "Bowl de pollo y quinoa", "servings": 1, "isLogged": false },
    { "date": "2026-12-22", "meal": "breakfast", "customName": "Tostadas con aguacate" }
  ]
}
"""

/// Entrenos exportados desde Hevy: comillas, comas dentro de campos y varios entrenos.
private let hevyCSV = """
title,start_time,end_time,description,exercise_title,superset_id,exercise_notes,set_index,set_type,weight_kg,reps,distance_km,duration_seconds,rpe
"Empuje, día 1","11 Dec 2024, 18:02","11 Dec 2024, 18:58","Buen ""entreno"", con energía",Press de banca,,"Agarre medio, pausa",0,warmup,60,10,,,
"Empuje, día 1","11 Dec 2024, 18:02","11 Dec 2024, 18:58","Buen ""entreno"", con energía",Press de banca,,"Agarre medio, pausa",1,normal,80,8,,,8.5
"Empuje, día 1","11 Dec 2024, 18:02","11 Dec 2024, 18:58","Buen ""entreno"", con energía",Press de banca,,"Agarre medio, pausa",2,dropset,60,12,,,
"Empuje, día 1","11 Dec 2024, 18:02","11 Dec 2024, 18:58","Buen ""entreno"", con energía",Press militar con barra,,,0,failure,40,6,,,9
"Tirón","14 Dec 2024, 07:10","14 Dec 2024, 08:00","",Dominadas,,,0,normal,0,5,,,
"Tirón","14 Dec 2024, 07:10","14 Dec 2024, 08:00","",Dominadas,,,1,normal,0,4,,,
"""

/// Plantilla genérica de rutinas, con día en español y en número.
private let routineCSV = """
routine,weekday,exercise,sets,reps_min,reps_max,rest_seconds,notes
Empuje,lunes,Press de banca,4,6,8,120,"Bajar despacio, 2 s"
Empuje,lunes,Press militar con barra,3,8,10,90,
Tirón,5,Dominadas,4,6,10,120,
Tirón,5,Remo con barra,4,8,10,90,
"""

/// Documento con todos los tipos, para probar la ida y vuelta exportar → importar.
private let richJSON = """
{
  "format": "forge",
  "version": 1,
  "exercises": [{ "name": "Sentadilla hack", "muscle": "legs", "equipment": "machine", "notes": "Máquina del gimnasio" }],
  "routines": [{ "name": "Pierna", "weekday": 3, "exercises": [{ "name": "Sentadilla hack", "sets": 3, "repsMin": 8, "repsMax": 10 }] }],
  "workouts": [{
    "name": "Piernas 12/12",
    "startedAt": "2026-12-12T18:00:00Z",
    "endedAt": "2026-12-12T19:05:00Z",
    "exercises": [{ "name": "Sentadilla hack", "sets": [
      { "weightKg": 100, "reps": 8, "rpe": 8, "kind": "normal" },
      { "weightKg": 90, "reps": 10, "kind": "drop" }
    ] }]
  }],
  "recipes": [{ "name": "Tortilla", "ingredients": [{ "name": "Huevo", "quantity": "2 unidades", "amount": 2, "unit": "ud" }], "steps": ["Bate los huevos."] }],
  "foodEntries": [{ "date": "2026-12-12", "meal": "breakfast", "name": "Tortilla", "kcal": 300, "proteinG": 20, "carbsG": 2, "fatG": 22, "source": "recipe", "recipe": "Tortilla" }],
  "pantry": [{ "name": "Huevos", "quantity": 6, "unit": "ud", "category": "dairy", "expiresAt": "2026-12-20", "minimumQuantity": 3 }],
  "mealPlan": [
    { "date": "2026-12-13", "meal": "dinner", "recipe": "Tortilla" },
    { "date": "2026-12-13", "meal": "snack", "customName": "Fruta" }
  ],
  "shopping": [{ "name": "Leche", "quantity": 1, "unit": "l", "category": "dairy", "isChecked": true }],
  "cardio": [{
    "kind": "run", "name": "Rodaje", "startedAt": "2026-12-10T07:00:00Z",
    "durationSeconds": 1800, "distanceMeters": 5000, "kcal": 300,
    "route": [
      { "lat": 40.41, "lon": -3.68, "alt": 650, "t": "2026-12-10T07:00:00Z" },
      { "lat": 40.42, "lon": -3.69, "t": "2026-12-10T07:10:00Z" }
    ]
  }],
  "bodyMeasurements": [{ "date": "2026-12-01", "weightKg": 82.4, "bodyFatPercent": 18.5 }],
  "sleep": [{ "bedtime": "2026-12-10T23:30:00", "wakeTime": "2026-12-11T07:15:00", "quality": 4, "awakenings": 1 }]
}
"""

struct DataTransferTests {
    /// Contenedor con la biblioteca de ejercicios y sin datos del usuario.
    private func makeContainer() throws -> ModelContainer {
        let container = try AppContainer.makeModelContainer(inMemory: true)
        try AppContainer.seedIfNeeded(in: container.mainContext)
        return container
    }

    /// Recuentos de cada tipo, en el mismo orden para comparar origen y destino.
    private func summary(_ context: ModelContext) throws -> [Int] {
        [
            try context.fetchCount(FetchDescriptor<Routine>()),
            try context.fetch(FetchDescriptor<WorkoutSession>()).filter(\.isFinished).count,
            try context.fetchCount(FetchDescriptor<Recipe>()),
            try context.fetchCount(FetchDescriptor<FoodEntry>()),
            try context.fetchCount(FetchDescriptor<PantryItem>()),
            try context.fetchCount(FetchDescriptor<MealPlanEntry>()),
            try context.fetchCount(FetchDescriptor<ShoppingItem>()),
            try context.fetchCount(FetchDescriptor<CardioActivity>()),
            try context.fetchCount(FetchDescriptor<BodyMeasurement>()),
            try context.fetchCount(FetchDescriptor<SleepSession>()),
            try context.fetch(FetchDescriptor<Exercise>()).filter(\.isCustom).count,
        ]
    }

    // MARK: Ejemplos del Docs

    @Test func routineExampleImportsWithoutIssues() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let preview = try ForgeImporter.preview(text: routineExampleJSON, fileName: "rutina-ejemplo.json", in: context)
        #expect(preview.issues.isEmpty)
        #expect(preview.canImport)
        #expect(preview.plan.routines.map(\.weekday) == [1, 2, 4, 5])
        #expect(preview.plan.routines.allSatisfy { $0.exercises.count == 4 })
    }

    @Test func mealPlanExampleImportsWithoutIssues() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let preview = try ForgeImporter.preview(text: mealPlanExampleJSON, fileName: "plan-comidas-ejemplo.json", in: context)
        #expect(preview.issues.isEmpty)
        #expect(preview.canImport)
        #expect(preview.plan.recipes.count == 2)
        #expect(preview.plan.mealPlan.count == 6)
    }

    // MARK: Validación

    @Test func invalidFieldsReportTheirPath() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let text = #"{"format":"forge","version":1,"routines":[{"name":"Mal","exercises":[{"name":"Press de banca","sets":0,"muscle":"tronco raro"}]}]}"#
        let preview = try ForgeImporter.preview(text: text, fileName: "x.json", in: context)
        let errorPaths = preview.issues.filter { $0.severity == .error }.map(\.path)
        #expect(preview.hasErrors)
        #expect(!preview.canImport)
        #expect(errorPaths.contains("routines[0].exercises[0].sets"))
        #expect(errorPaths.contains("routines[0].exercises[0].muscle"))
    }

    @Test func missingFormatIsAnError() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let preview = try ForgeImporter.preview(text: #"{"routines":[{"name":"A"}]}"#, fileName: nil, in: context)
        #expect(preview.issues.contains { $0.path == "format" && $0.severity == .error })
    }

    @Test func typeMismatchNamesTheField() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let text = #"{"format":"forge","version":1,"routines":[{"name":"A","exercises":[{"name":"Dominadas","sets":"cuatro"}]}]}"#
        do {
            _ = try ForgeImporter.preview(text: text, fileName: "x.json", in: context)
            Issue.record("Debería fallar con un tipo incorrecto")
        } catch let error as DataTransferError {
            guard case .decoding(let message) = error else {
                Issue.record("Error inesperado: \(error)")
                return
            }
            #expect(message.contains("routines[0].exercises[0].sets"))
        }
    }

    // MARK: Emparejamiento de nombres y enums

    @Test func exerciseNamesMatchIgnoringCaseAndAccents() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let text = #"{"format":"forge","version":1,"routines":[{"name":"Pierna","exercises":[{"name":"SENTADILLA bulgara"},{"name":"press de BANCA"}]}]}"#
        let preview = try ForgeImporter.preview(text: text, fileName: "x.json", in: context)
        #expect(preview.newExerciseNames.isEmpty)
        #expect(preview.issues.isEmpty)
    }

    @Test func unknownExerciseIsReportedAsNew() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let text = #"{"format":"forge","version":1,"routines":[{"name":"Pierna","exercises":[{"name":"Mi ejercicio raro","muscle":"pecho"}]}]}"#
        let preview = try ForgeImporter.preview(text: text, fileName: "x.json", in: context)
        #expect(preview.newExerciseNames == ["Mi ejercicio raro"])
        #expect(preview.canImport)

        let result = try ForgeImporter.apply(preview, in: context)
        #expect(result.createdExercises == 1)
        let created = try context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Mi ejercicio raro" }
        #expect(created?.isCustom == true)
        #expect(created?.muscle == .chest)
        #expect(created?.equipment == .other)
    }

    @Test func spanishTitlesMapToEnums() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let text = #"{"format":"forge","version":1,"routines":[{"name":"Brazos","exercises":[{"name":"Curl con barra","muscle":"Bíceps"},{"name":"Press de banca","muscle":"pecho"}]}]}"#
        let preview = try ForgeImporter.preview(text: text, fileName: "x.json", in: context)
        #expect(preview.plan.routines.first?.exercises.map(\.muscle) == [.biceps, .chest])
    }

    // MARK: Reemplazar y omitir

    @Test func replaceAndSkipExistingRoutines() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let first = try ForgeImporter.preview(text: routineExampleJSON, fileName: "rutina.json", in: context)
        _ = try ForgeImporter.apply(first, in: context)
        #expect(try context.fetchCount(FetchDescriptor<Routine>()) == 4)

        let change = #"{"format":"forge","version":1,"routines":[{"name":"Empuje","exercises":[{"name":"Press de banca","sets":5}]}]}"#
        let again = try ForgeImporter.preview(text: change, fileName: "cambio.json", in: context)
        #expect(again.routineConflicts == ["Empuje"])

        let skipped = try ForgeImporter.apply(again, options: ImportOptions(existingPolicy: .skip), in: context)
        #expect(skipped.skipped == 1)
        let afterSkip = try context.fetch(FetchDescriptor<Routine>()).first { $0.name == "Empuje" }
        #expect(afterSkip?.sortedExercises.first?.targetSets == 4)

        _ = try ForgeImporter.apply(again, options: ImportOptions(existingPolicy: .replace), in: context)
        let routines = try context.fetch(FetchDescriptor<Routine>())
        #expect(routines.count == 4)
        #expect(routines.filter { $0.name == "Empuje" }.count == 1)
        #expect(routines.first { $0.name == "Empuje" }?.sortedExercises.first?.targetSets == 5)
    }

    // MARK: CSV

    @Test func csvParserHandlesQuotesCommasAndNewlines() {
        let rows = CSVParser.parse("a,\"b, c\",\"d \"\"e\"\"\"\n1,\"línea\nnueva\",3\n")
        #expect(rows == [["a", "b, c", "d \"e\""], ["1", "línea\nnueva", "3"]])
    }

    @Test func hevyCSVGroupsWorkoutsAndSets() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let preview = try ForgeImporter.preview(text: hevyCSV, fileName: "workouts.csv", in: context)
        #expect(preview.issues.filter { $0.severity == .error }.isEmpty)
        #expect(preview.plan.workouts.count == 2)

        let first = preview.plan.workouts[0]
        #expect(first.name == "Empuje, día 1")
        #expect(first.notes == "Buen \"entreno\", con energía")
        #expect(first.endedAt > first.startedAt)
        #expect(first.exercises.map(\.exerciseName) == ["Press de banca", "Press militar con barra"])
        #expect(first.exercises[0].notes == "Agarre medio, pausa")
        #expect(first.exercises[0].sets.count == 3)
        #expect(first.exercises[0].sets.map(\.kind) == [.warmup, .normal, .drop])
        #expect(first.exercises[0].sets[1].weightKg == 80)
        #expect(first.exercises[0].sets[1].rpe == 8.5)
        #expect(first.exercises[1].sets[0].kind == .failure)
        #expect(preview.plan.workouts[1].exercises[0].sets.count == 2)
        #expect(preview.newExerciseNames.isEmpty)
    }

    @Test func genericRoutineCSVIsGroupedByRoutine() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        let preview = try ForgeImporter.preview(text: routineCSV, fileName: "rutinas.csv", in: context)
        #expect(preview.issues.filter { $0.severity == .error }.isEmpty)
        #expect(preview.plan.routines.count == 2)
        #expect(preview.plan.routines.map(\.weekday) == [1, 5])
        #expect(preview.plan.routines[0].exercises.count == 2)
        #expect(preview.plan.routines[0].exercises[0].notes == "Bajar despacio, 2 s")
        #expect(preview.plan.routines[0].exercises[1].notes == "")
        #expect(preview.plan.routines[1].exercises[0].restSeconds == 120)
    }

    @Test func unknownCSVIsRejected() throws {
        let container = try makeContainer()
        let context = container.mainContext
        defer { _ = container }
        #expect(throws: DataTransferError.self) {
            try ForgeImporter.preview(text: "columna1,columna2\n1,2", fileName: "x.csv", in: context)
        }
    }

    // MARK: Fechas

    @Test func datesAcceptIsoDayAndHevyFormats() {
        #expect(DataTransferDate.parse("2026-12-16T18:30:00Z") != nil)
        #expect(DataTransferDate.parse("2026-12-16T18:30:00") != nil)
        #expect(DataTransferDate.parse("2026-12-16") != nil)
        #expect(DataTransferDate.parse("16 Dec 2026, 18:30") != nil)
        #expect(DataTransferDate.parse("mañana") == nil)
    }

    // MARK: Ida y vuelta

    @Test func exportThenImportKeepsCounts() throws {
        let sourceContainer = try makeContainer()
        let source = sourceContainer.mainContext
        defer { _ = sourceContainer }
        _ = try ForgeImporter.apply(try ForgeImporter.preview(text: routineExampleJSON, in: source), in: source)
        _ = try ForgeImporter.apply(try ForgeImporter.preview(text: mealPlanExampleJSON, in: source), in: source)
        _ = try ForgeImporter.apply(try ForgeImporter.preview(text: richJSON, in: source), in: source)
        let original = try summary(source)
        #expect(original.reduce(0, +) > 0)

        let backup = try ForgeExporter.backupData(in: source)
        let text = String(decoding: backup, as: UTF8.self)

        let targetContainer = try makeContainer()
        let target = targetContainer.mainContext
        defer { _ = targetContainer }
        let preview = try ForgeImporter.preview(text: text, fileName: ForgeExporter.suggestedFileName(), in: target)
        #expect(preview.issues.filter { $0.severity == .error }.isEmpty)
        #expect(preview.canImport)
        _ = try ForgeImporter.apply(preview, in: target)

        #expect(try summary(target) == original)
        let cardio = try target.fetch(FetchDescriptor<CardioActivity>()).first
        #expect(cardio?.route.count == 2)
    }

    @Test func suggestedBackupNameUsesDate() {
        let date = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 12)) ?? .now
        #expect(ForgeExporter.suggestedFileName(for: date) == "Forge-copia-2026-12-16.json")
    }
}
