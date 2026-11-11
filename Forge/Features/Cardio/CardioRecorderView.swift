import SwiftData
import SwiftUI
import UIKit

/// Pantalla de grabación a pantalla completa: configuración, grabación en vivo y revisión para guardar.
struct CardioRecorderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppServices.self) private var services
    @Query(sort: \BodyMeasurement.date, order: .reverse) private var measurements: [BodyMeasurement]
    @Query(sort: \CardioActivity.startedAt, order: .reverse) private var activities: [CardioActivity]

    @State private var session = CardioRecordingSession()

    var body: some View {
        NavigationStack {
            Group {
                switch session.phase {
                case .setup:
                    CardioRecorderSetupView(session: session) {
                        dismiss()
                    }
                case .recording:
                    CardioLiveView(session: session)
                case .review:
                    if let recording = session.recording {
                        CardioSaveView(
                            recording: recording,
                            kind: session.kind,
                            history: activities,
                            weightKg: session.weightKg,
                            onSaved: {
                                session.reset()
                                dismiss()
                            },
                            onDiscard: {
                                session.discard()
                                dismiss()
                            }
                        )
                    }
                }
            }
            .animation(.smooth, value: session.phase)
        }
        .interactiveDismissDisabled(session.phase != .setup)
        .onAppear {
            session.weightKg = measurements.first { $0.weightKg > 0 }?.weightKg
        }
        .onChange(of: session.phase, initial: true) { _, phase in
            UIApplication.shared.isIdleTimerDisabled = phase == .recording
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
}

#Preview {
    Color.clear
        .fullScreenCover(isPresented: .constant(true)) {
            CardioRecorderView()
                .environment(AppServices())
                .modelContainer(PreviewData.container)
        }
}
