import SwiftUI

/// Proveedor de análisis de comida. La clave de API, si el proveedor la necesita, va al Llavero.
/// Sin proveedores disponibles solo muestra la función como "Próximamente".
struct SettingsFoodAnalysisSection: View {
    @Environment(AppServices.self) private var services

    @State private var apiKey = ""
    @State private var hasStoredKey = false
    @State private var errorMessage: String?

    private let keychain = KeychainStore()

    var body: some View {
        let registry = services.foodAnalyzers
        if registry.isAvailable {
            analyzerSection(registry)
        } else {
            comingSoonSection
        }
    }

    private var comingSoonSection: some View {
        Section {
            LabeledContent {
                ComingSoonBadge()
            } label: {
                Label("Análisis de fotos con IA", systemImage: "camera.viewfinder")
            }
        } header: {
            Text("Análisis de comida")
        } footer: {
            Text("Próximamente podrás hacer una foto de tu comida y la IA estimará sus calorías y macros. Mientras tanto, registra tus comidas a mano o desde una receta.")
        }
    }

    private func analyzerSection(_ registry: FoodAnalyzerRegistry) -> some View {
        Section {
            Picker("Proveedor", selection: Bindable(registry).selectedID) {
                ForEach(registry.analyzers, id: \.id) { analyzer in
                    Text(analyzer.displayName).tag(analyzer.id)
                }
            }

            if registry.current.requiresAPIKey {
                if hasStoredKey {
                    LabeledContent("Clave de API", value: "Guardada")
                    Button("Borrar clave", role: .destructive) {
                        deleteKey()
                    }
                }
                SecureField(hasStoredKey ? "Sustituir clave de API" : "Clave de API", text: $apiKey)
                    .textContentType(.password)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button("Guardar clave") {
                    saveKey()
                }
                .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        } header: {
            Text("Análisis de comida")
        } footer: {
            Text(footerText(for: registry.current))
        }
        .onAppear { refreshKeyState() }
        .onChange(of: registry.selectedID) { _, _ in
            apiKey = ""
            refreshKeyState()
        }
        .errorAlert("Clave de API", message: $errorMessage)
    }

    private func footerText(for analyzer: any FoodAnalyzer) -> String {
        let note = "Hoy solo hay un analizador de demostración: devuelve platos de ejemplo y no analiza tu foto de verdad."
        guard analyzer.requiresAPIKey else { return note }
        return "\(note) La clave se guarda cifrada en el Llavero del dispositivo y nunca se muestra."
    }

    private func keyName(for analyzer: any FoodAnalyzer) -> String {
        "foodAnalysis.apiKey.\(analyzer.id)"
    }

    private func refreshKeyState() {
        do {
            hasStoredKey = try keychain.read(keyName(for: services.foodAnalyzers.current)) != nil
        } catch {
            hasStoredKey = false
            errorMessage = error.localizedDescription
        }
    }

    private func saveKey() {
        do {
            let value = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            try keychain.save(value, for: keyName(for: services.foodAnalyzers.current))
            apiKey = ""
            hasStoredKey = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deleteKey() {
        do {
            try keychain.delete(keyName(for: services.foodAnalyzers.current))
            hasStoredKey = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
