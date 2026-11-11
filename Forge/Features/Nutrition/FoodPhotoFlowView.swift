import PhotosUI
import SwiftUI
import UIKit

/// Origen inicial de la foto. El flujo lo abre directamente con la cámara o la galería.
enum FoodPhotoSource: Hashable {
    case camera
    case gallery
}

/// Flujo completo de "Añadir por foto": elegir foto, pista opcional, análisis, revisión o manual.
struct FoodPhotoFlowView: View {
    let day: Date
    let initialSource: FoodPhotoSource

    private enum Stage {
        case choose
        case confirm(photo: Data)
        case analyzing(photo: Data, hint: String?)
        case failed(message: String, photo: Data, hint: String?)
        case review(FoodReviewPayload)
        case manual(FoodDraft)
    }

    @State private var stage: Stage = .choose
    @State private var hint = ""
    @State private var showCamera = false
    @State private var showGallery = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var analysisTask: Task<Void, Never>?
    @State private var errorMessage: String?

    @Environment(AppServices.self) private var services
    @Environment(\.dismiss) private var dismiss

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    private var entryDate: Date {
        NutritionMath.combine(day: day, timeOf: .now)
    }

    private var defaultMeal: MealType {
        NutritionMath.defaultMeal(forHour: Calendar.current.component(.hour, from: .now))
    }

    /// Las etapas de formulario tienen su propia barra; el resto usa el botón Cancelar del flujo.
    private var isFormStage: Bool {
        switch stage {
        case .review, .manual: true
        default: false
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                switch stage {
                case .choose:
                    chooseView
                case .confirm(let photo):
                    confirmView(photo: photo)
                case .analyzing(let photo, let hint):
                    FoodAnalyzingView(photo: photo, hint: hint)
                case .failed(let message, let photo, let hint):
                    failedView(message: message, photo: photo, hint: hint)
                case .review(let payload):
                    FoodReviewView(payload: payload)
                case .manual(let draft):
                    FoodEntryFormView(editing: nil, initial: draft)
                }
            }
            .navigationTitle("Añadir comida")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isFormStage {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { dismiss() }
                    }
                }
            }
        }
        .photosPicker(isPresented: $showGallery, selection: $pickerItem, matching: .images)
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(
                onCapture: { data in
                    showCamera = false
                    stage = .confirm(photo: data)
                },
                onCancel: { showCamera = false }
            )
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await loadPicked(item) }
        }
        .task {
            switch initialSource {
            case .camera where cameraAvailable:
                showCamera = true
            case .camera, .gallery:
                showGallery = true
            }
        }
        .onDisappear {
            analysisTask?.cancel()
        }
        .errorAlert($errorMessage)
    }

    // MARK: Etapas

    private var chooseView: some View {
        VStack(spacing: Theme.Spacing.l) {
            Spacer()
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(Theme.nutrition)
            Text("Fotografía tu plato")
                .font(.title2.weight(.semibold))
            Text("Forge estima calorías y macros. Puedes añadir una pista y corregir el resultado antes de guardar.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()

            if cameraAvailable {
                Button("Hacer foto", systemImage: "camera.fill") {
                    showCamera = true
                }
                .buttonStyle(PrimaryButton(tint: Theme.nutrition))

                Button("Elegir de la galería", systemImage: "photo.on.rectangle") {
                    showGallery = true
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            } else {
                Button("Elegir de la galería", systemImage: "photo.on.rectangle") {
                    showGallery = true
                }
                .buttonStyle(PrimaryButton(tint: Theme.nutrition))
                Text("La cámara no está disponible en este dispositivo.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button("Introducir a mano") {
                stage = .manual(FoodDraft(meal: defaultMeal, date: entryDate))
            }
            .font(.subheadline.weight(.medium))
        }
        .padding(Theme.Spacing.l)
    }

    private func confirmView(photo: Data) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                PhotoPreview(data: photo, height: 300)

                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Label("Pista (opcional)", systemImage: "text.bubble")
                            .font(.subheadline.weight(.medium))
                        TextField("p. ej. 2 huevos y tostada", text: $hint, axis: .vertical)
                            .lineLimit(1...3)
                    }
                }

                Text("La estimación es orientativa; siempre puedes corregir los valores antes de guardar.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button("Analizar comida") {
                    analyze(photo: photo, hint: trimmedHint)
                }
                .buttonStyle(PrimaryButton(tint: Theme.nutrition))

                Button("Elegir otra foto") {
                    stage = .choose
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.vertical, Theme.Spacing.m)
        }
    }

    private func failedView(message: String, photo: Data, hint: String?) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                PhotoPreview(data: photo, height: 200)

                Label("No se pudo analizar", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Text(message)
                    .foregroundStyle(.secondary)

                Button("Reintentar") {
                    analyze(photo: photo, hint: hint)
                }
                .buttonStyle(PrimaryButton(tint: Theme.nutrition))

                Button("Introducir a mano") {
                    stage = .manual(
                        FoodDraft(meal: defaultMeal, date: entryDate, source: .photo, photoData: photo)
                    )
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .frame(maxWidth: .infinity)

                Button("Elegir otra foto") {
                    stage = .choose
                }
                .frame(maxWidth: .infinity)
            }
            .padding(Theme.Spacing.m)
        }
    }

    // MARK: Acciones

    private var trimmedHint: String? {
        let text = hint.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private func loadPicked(_ item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                stage = .confirm(photo: data)
            } else {
                errorMessage = "No se pudo leer la foto seleccionada."
            }
        } catch {
            errorMessage = "No se pudo cargar la foto: \(error.localizedDescription)"
        }
        pickerItem = nil
    }

    private func analyze(photo: Data, hint: String?) {
        analysisTask?.cancel()
        stage = .analyzing(photo: photo, hint: hint)

        let analyzer = services.foodAnalyzers.current
        let date = entryDate
        let meal = defaultMeal

        analysisTask = Task {
            do {
                // Reducir y recomprimir fuera del hilo principal.
                let jpeg = try await Task.detached(priority: .userInitiated) {
                    try ImagePreprocessor.jpegForAnalysis(from: photo)
                }.value
                let result = try await analyzer.analyze(imageData: jpeg, hint: hint)
                try Task.checkCancellation()
                stage = .review(
                    FoodReviewPayload(
                        draft: FoodDraft(analysis: result, meal: meal, date: date, photoData: jpeg),
                        confidence: result.confidence,
                        items: result.items,
                        notes: result.notes
                    )
                )
            } catch is CancellationError {
                return
            } catch {
                stage = .failed(message: error.localizedDescription, photo: photo, hint: hint)
            }
        }
    }
}

#Preview {
    FoodPhotoFlowView(day: .now, initialSource: .gallery)
        .environment(AppServices(foodAnalyzers: FoodAnalyzerRegistry(defaults: .standard)))
        .modelContainer(PreviewData.container)
}
