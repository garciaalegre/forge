import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Importar JSON "forge" o CSV desde un archivo o el portapapeles. Siempre muestra una vista previa antes de escribir.
struct DataImportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    private let suggestion: DataImportSuggestion

    @State private var isFileImporterPresented = false
    @State private var preview: ImportPreview?
    @State private var sourceName: String?
    @State private var policy = ExistingItemPolicy.replace
    @State private var result: ImportResult?
    @State private var errorMessage: String?

    /// `suggestion` solo cambia el texto de ayuda: otras pestañas abren esta hoja con su contexto.
    init(suggestion: DataImportSuggestion = .general) {
        self.suggestion = suggestion
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(AIImportInstructions.intro(for: suggestion))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button("Copiar instrucciones para la IA", systemImage: "doc.on.doc") {
                        UIPasteboard.general.string = AIImportInstructions.text
                    }
                } header: {
                    Text("Crear con IA")
                } footer: {
                    Text("Pega las instrucciones en ChatGPT o Claude y añade lo que quieres, por ejemplo: «Créame una rutina de 4 días para ganar masa». Luego pega la respuesta aquí.")
                }

                Section {
                    Button("Elegir archivo", systemImage: "folder") {
                        isFileImporterPresented = true
                    }
                    Button("Pegar desde el portapapeles", systemImage: "doc.on.clipboard") {
                        pasteFromClipboard()
                    }
                } header: {
                    Text("Origen")
                } footer: {
                    if let sourceName {
                        Text("Último origen: \(sourceName)")
                    } else {
                        Text("Acepta archivos JSON y CSV (workouts.csv de Hevy o la plantilla de rutinas).")
                    }
                }

                if let preview {
                    ImportPreviewSections(preview: preview, policy: $policy) {
                        runImport()
                    }
                }

                if let result {
                    ImportResultSection(result: result)
                }
            }
            .navigationTitle("Importar datos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .fileImporter(
                isPresented: $isFileImporterPresented,
                allowedContentTypes: [.json, .commaSeparatedText, .plainText]
            ) { selection in
                handleFile(selection)
            }
            .errorAlert("Importar", message: $errorMessage)
        }
    }

    // MARK: Origen

    private func handleFile(_ selection: Result<URL, Error>) {
        do {
            let url = try selection.get()
            let isScoped = url.startAccessingSecurityScopedResource()
            defer {
                if isScoped { url.stopAccessingSecurityScopedResource() }
            }
            let text = try String(contentsOf: url, encoding: .utf8)
            load(text: text, fileName: url.lastPathComponent)
        } catch {
            errorMessage = "No se pudo leer el archivo: \(error.localizedDescription)"
        }
    }

    private func pasteFromClipboard() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            errorMessage = DataTransferError.emptyClipboard.errorDescription
            return
        }
        load(text: text, fileName: nil)
    }

    private func load(text: String, fileName: String?) {
        result = nil
        do {
            preview = try ForgeImporter.preview(text: text, fileName: fileName, in: context)
            sourceName = fileName ?? "texto pegado"
        } catch {
            preview = nil
            errorMessage = error.localizedDescription
        }
    }

    private func runImport() {
        guard let preview else { return }
        do {
            result = try ForgeImporter.apply(preview, options: ImportOptions(existingPolicy: policy), in: context)
            self.preview = nil
        } catch {
            errorMessage = "No se pudo importar: \(error.localizedDescription)"
        }
    }
}

#Preview {
    DataImportView(suggestion: .routines)
        .modelContainer(PreviewData.container)
}
