import CoreLocation
import SwiftUI
import UIKit

/// Configuración previa a grabar: tipo de actividad y permiso de ubicación.
struct CardioRecorderSetupView: View {
    @Bindable var session: CardioRecordingSession
    var onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Text("¿Qué vas a hacer?")
                    .font(.title2.weight(.semibold))

                kindGrid

                permissionCard

                if let message = session.errorMessage {
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }
            }
            .padding(Theme.Spacing.m)
        }
        .safeAreaInset(edge: .bottom) {
            startButton
                .padding(Theme.Spacing.m)
                .background(.bar)
        }
        .navigationTitle("Nueva actividad")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cerrar", action: onClose)
            }
        }
    }

    private var kindGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.Spacing.m) {
            ForEach(CardioKind.allCases) { kind in
                let selected = session.kind == kind
                Button {
                    withAnimation(.snappy) { session.kind = kind }
                } label: {
                    VStack(spacing: Theme.Spacing.s) {
                        Image(systemName: kind.symbol)
                            .font(.system(size: 34))
                        Text(kind.title)
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity, minHeight: 110)
                    .foregroundStyle(selected ? .white : Theme.cardio)
                    .background(
                        selected ? Theme.cardio : Theme.cardio.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private var permissionCard: some View {
        switch session.tracker.authorization {
        case .authorizedWhenInUse, .authorizedAlways:
            Label("Ubicación lista. Forge solo la usa mientras grabas.", systemImage: "location.fill")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        case .denied, .restricted:
            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Label("Falta el permiso de ubicación", systemImage: "location.slash.fill")
                        .font(.headline)
                    Text("Sin ubicación no podemos dibujar la ruta ni medir la distancia. Actívala en Ajustes > Forge > Ubicación.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let settings = URL(string: UIApplication.openSettingsURLString) {
                        Link("Abrir Ajustes", destination: settings)
                            .font(.subheadline.weight(.semibold))
                    }
                }
            }
        default:
            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Label("Permite la ubicación", systemImage: "location.fill")
                        .font(.headline)
                    Text("Forge usa tu ubicación solo mientras la app está abierta, para dibujar la ruta, el ritmo y el desnivel de tu actividad.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var startButton: some View {
        if session.isAuthorized {
            Button {
                session.start()
            } label: {
                Label("Empezar", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButton(tint: Theme.cardio))
        } else if session.tracker.authorization == .notDetermined {
            Button {
                session.tracker.requestAuthorization()
            } label: {
                Label("Permitir ubicación", systemImage: "location.fill")
            }
            .buttonStyle(PrimaryButton(tint: Theme.cardio))
        } else {
            Button("Empezar") {}
                .buttonStyle(PrimaryButton(tint: Theme.cardio))
                .disabled(true)
        }
    }
}

#Preview {
    NavigationStack {
        CardioRecorderSetupView(session: CardioRecordingSession()) {}
    }
}
