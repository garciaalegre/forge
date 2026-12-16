import SwiftUI

/// Vista previa de la importación: recuentos, avisos, duplicados y botón de importar.
struct ImportPreviewSections: View {
    let preview: ImportPreview
    @Binding var policy: ExistingItemPolicy
    let onImport: () -> Void

    var body: some View {
        Section("Vista previa") {
            if preview.countRows.isEmpty {
                Text("No hay datos que importar.")
                    .foregroundStyle(.secondary)
            }
            ForEach(preview.countRows) { row in
                LabeledContent(row.title, value: "\(row.count)")
            }
        }

        if !preview.issues.isEmpty {
            Section("Avisos") {
                ForEach(preview.issues) { issue in
                    Label(issue.text, systemImage: issue.severity == .error ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(issue.severity == .error ? Color.red : Color.orange)
                }
            }
        }

        if !preview.routineConflicts.isEmpty || !preview.recipeConflicts.isEmpty {
            Section {
                Picker("Si ya existe", selection: $policy) {
                    ForEach(ExistingItemPolicy.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Ya existen")
            } footer: {
                Text(conflictsText)
            }
        }

        Section {
            Button("Importar") {
                onImport()
            }
            .buttonStyle(PrimaryButton())
            .disabled(!preview.canImport)
            .listRowBackground(Color.clear)
        } footer: {
            if preview.hasErrors {
                Text("Corrige los errores del archivo para poder importarlo.")
            }
        }
    }

    private var conflictsText: String {
        let names = (preview.routineConflicts + preview.recipeConflicts).prefix(5).joined(separator: ", ")
        return "Ya existen: \(names). «Reemplazar» borra la versión actual y guarda la nueva; «Omitir» conserva la actual."
    }
}

/// Resumen tras importar.
struct ImportResultSection: View {
    let result: ImportResult

    var body: some View {
        Section {
            if result.rows.isEmpty {
                Text("No se añadió nada.")
                    .foregroundStyle(.secondary)
            }
            ForEach(result.rows) { row in
                LabeledContent(row.title, value: "\(row.count)")
            }
            if result.skipped > 0 {
                LabeledContent("Omitidos (ya existían)", value: "\(result.skipped)")
            }
        } header: {
            Text("Importado")
        } footer: {
            Text("Los ejercicios que no estaban en la biblioteca se han creado como personalizados.")
        }
    }
}
