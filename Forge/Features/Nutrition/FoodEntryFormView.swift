import SwiftData
import SwiftUI

/// Formulario de comida manual, de edición o de revisión tras analizar una foto (con su propia barra).
struct FoodEntryFormView: View {
    let editing: FoodEntry?

    @State private var draft: FoodDraft
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppServices.self) private var services

    init(editing: FoodEntry?, initial: FoodDraft) {
        self.editing = editing
        _draft = State(initialValue: initial)
    }

    var body: some View {
        Form {
            FoodDraftFields(draft: $draft)
        }
        .navigationTitle(editing == nil ? "Nueva comida" : "Editar comida")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") { save() }
                    .disabled(!draft.isValid)
            }
        }
        .errorAlert($errorMessage)
    }

    private func save() {
        do {
            try FoodEntryWriter.save(draft, editing: editing, in: context, healthKit: services.healthKit)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Nueva") {
    NavigationStack {
        FoodEntryFormView(editing: nil, initial: FoodDraft(meal: .lunch))
    }
    .environment(AppServices())
    .modelContainer(PreviewData.container)
}

#Preview("Editar") {
    let entry = (try? PreviewData.container.mainContext.fetch(FetchDescriptor<FoodEntry>()))?.first
    NavigationStack {
        FoodEntryFormView(editing: entry, initial: entry.map(FoodDraft.init(entry:)) ?? FoodDraft())
    }
    .environment(AppServices())
    .modelContainer(PreviewData.container)
}
