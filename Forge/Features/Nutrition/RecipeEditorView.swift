import PhotosUI
import SwiftData
import SwiftUI

/// Crear o editar una receta. Trabaja sobre borradores; no toca el modelo hasta guardar.
struct RecipeEditorView: View {
    let recipe: Recipe?

    @State private var name: String
    @State private var summary: String
    @State private var servings: Int
    @State private var prepMinutes: Int
    @State private var kcal: Double
    @State private var proteinG: Double
    @State private var carbsG: Double
    @State private var fatG: Double
    @State private var isFavorite: Bool
    @State private var photoData: Data?
    @State private var ingredients: [IngredientDraft]
    @State private var steps: [StepDraft]
    @State private var pickerItem: PhotosPickerItem?
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    init(recipe: Recipe?) {
        self.recipe = recipe
        _name = State(initialValue: recipe?.name ?? "")
        _summary = State(initialValue: recipe?.summary ?? "")
        _servings = State(initialValue: recipe?.servings ?? 1)
        _prepMinutes = State(initialValue: recipe?.prepMinutes ?? 0)
        _kcal = State(initialValue: recipe?.kcalPerServing ?? 0)
        _proteinG = State(initialValue: recipe?.proteinPerServing ?? 0)
        _carbsG = State(initialValue: recipe?.carbsPerServing ?? 0)
        _fatG = State(initialValue: recipe?.fatPerServing ?? 0)
        _isFavorite = State(initialValue: recipe?.isFavorite ?? false)
        _photoData = State(initialValue: recipe?.photoData)
        _ingredients = State(initialValue: (recipe?.sortedIngredients ?? []).map {
            IngredientDraft(name: $0.name, quantity: $0.quantity)
        })
        _steps = State(initialValue: (recipe?.steps ?? []).map { StepDraft(text: $0) })
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section {
                photoRow
            }

            Section("Receta") {
                TextField("Nombre", text: $name)
                TextField("Descripción breve", text: $summary, axis: .vertical)
                    .lineLimit(1...3)
                Stepper("Raciones: \(servings)", value: $servings, in: 1...50)
                Stepper("Tiempo: \(prepMinutes) min", value: $prepMinutes, in: 0...600, step: 5)
                Toggle("Favorita", isOn: $isFavorite)
            }

            Section {
                NumberRow(title: "Calorías", unit: "kcal", value: $kcal)
                NumberRow(title: "Proteína", value: $proteinG)
                NumberRow(title: "Carbohidratos", value: $carbsG)
                NumberRow(title: "Grasa", value: $fatG)
            } header: {
                Text("Valores por ración")
            }

            Section {
                ForEach($ingredients) { $ingredient in
                    HStack {
                        TextField("Ingrediente", text: $ingredient.name)
                        TextField("Cantidad", text: $ingredient.quantity)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: 130)
                    }
                }
                .onDelete { ingredients.remove(atOffsets: $0) }
                .onMove { ingredients.move(fromOffsets: $0, toOffset: $1) }

                Button("Añadir ingrediente", systemImage: "plus") {
                    ingredients.append(IngredientDraft())
                }
            } header: {
                Text("Ingredientes")
            }

            Section {
                ForEach($steps) { $step in
                    TextField("Describe el paso", text: $step.text, axis: .vertical)
                        .lineLimit(1...5)
                }
                .onDelete { steps.remove(atOffsets: $0) }
                .onMove { steps.move(fromOffsets: $0, toOffset: $1) }

                Button("Añadir paso", systemImage: "plus") {
                    steps.append(StepDraft())
                }
            } header: {
                Text("Pasos")
            }
        }
        .navigationTitle(recipe == nil ? "Nueva receta" : "Editar receta")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") { save() }
                    .disabled(!canSave)
            }
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await loadPhoto(item) }
        }
        .errorAlert($errorMessage)
    }

    private var photoRow: some View {
        let hasPhoto = photoData != nil
        return VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            if let photoData {
                PhotoPreview(data: photoData, height: 180)
            }
            HStack {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label(hasPhoto ? "Cambiar foto" : "Añadir foto", systemImage: "photo")
                }
                if hasPhoto {
                    Spacer()
                    Button("Quitar foto", role: .destructive) {
                        photoData = nil
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                photoData = try await Task.detached(priority: .userInitiated) {
                    try ImagePreprocessor.jpegForAnalysis(from: data, maxDimension: 1200, compressionQuality: 0.8)
                }.value
            }
        } catch {
            errorMessage = "No se pudo cargar la foto: \(error.localizedDescription)"
        }
        pickerItem = nil
    }

    private func save() {
        let target: Recipe
        if let recipe {
            target = recipe
        } else {
            target = Recipe()
            context.insert(target)
        }

        target.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        target.summary = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        target.servings = servings
        target.prepMinutes = prepMinutes
        target.kcalPerServing = kcal
        target.proteinPerServing = proteinG
        target.carbsPerServing = carbsG
        target.fatPerServing = fatG
        target.isFavorite = isFavorite
        target.photoData = photoData
        target.steps = steps
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // Los ingredientes se reemplazan completos para que el orden quede explícito en `order`.
        for old in target.ingredients {
            context.delete(old)
        }
        let kept = ingredients.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for (index, ingredient) in kept.enumerated() {
            context.insert(
                RecipeIngredient(
                    name: ingredient.name.trimmingCharacters(in: .whitespacesAndNewlines),
                    quantity: ingredient.quantity.trimmingCharacters(in: .whitespacesAndNewlines),
                    order: index,
                    recipe: target
                )
            )
        }

        do {
            try context.save()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct IngredientDraft: Identifiable {
    let id = UUID()
    var name: String
    var quantity: String

    init(name: String = "", quantity: String = "") {
        self.name = name
        self.quantity = quantity
    }
}

private struct StepDraft: Identifiable {
    let id = UUID()
    var text: String

    init(text: String = "") {
        self.text = text
    }
}

#Preview {
    NavigationStack {
        RecipeEditorView(recipe: nil)
    }
    .modelContainer(PreviewData.container)
}
