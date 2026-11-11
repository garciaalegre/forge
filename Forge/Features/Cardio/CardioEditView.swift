import SwiftData
import SwiftUI

/// Edición de nombre, tipo y notas de una actividad. Las métricas y la ruta no se editan.
struct CardioEditView: View {
    let activity: CardioActivity

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var kind: CardioKind = .run
    @State private var notes = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Actividad") {
                    TextField("Nombre", text: $name)
                    Picker("Tipo", selection: $kind) {
                        ForEach(CardioKind.allCases) { option in
                            Label(option.title, systemImage: option.symbol).tag(option)
                        }
                    }
                }
                Section("Notas") {
                    TextField("Notas", text: $notes, axis: .vertical)
                        .lineLimit(3...8)
                }
            }
            .navigationTitle("Editar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: save)
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                name = activity.name
                kind = activity.kind
                notes = activity.notes
            }
            .alert("No se pudo guardar", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            activity.name = trimmedName
        }
        activity.kind = kind
        activity.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    CardioEditView(activity: CardioActivity(kind: .hike, name: "Senderismo en la sierra"))
        .modelContainer(PreviewData.container)
}
