import SwiftData
import SwiftUI

/// Detalle de una actividad: mapa, métricas, parciales, gráficas, notas y acciones de editar y borrar.
struct CardioDetailView: View {
    let activity: CardioActivity

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @State private var errorMessage: String?

    private var route: [RoutePoint] {
        activity.route
    }

    private var splits: [CardioSplit] {
        CardioMath.splits(for: route)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                header

                CardioRouteMap(points: route)
                    .frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

                CardioStatTiles(
                    kind: activity.kind,
                    distanceMeters: activity.distanceMeters,
                    durationSeconds: activity.durationSeconds,
                    elevationGainMeters: activity.elevationGainMeters,
                    kcal: activity.kcal,
                    avgHeartRate: activity.avgHeartRate
                )

                if !splits.isEmpty {
                    CardioSplitsSection(
                        splits: splits,
                        kind: activity.kind,
                        bestKilometerSeconds: CardioMath.bestSegmentSeconds(route, meters: 1000)
                    )
                }

                let pace = CardioMath.paceSeries(route)
                if pace.count > 1 {
                    CardioPaceChart(series: pace, kind: activity.kind)
                }

                let profile = CardioMath.elevationProfile(route)
                if let minimum = profile.map(\.altitude).min(), let maximum = profile.map(\.altitude).max(), maximum - minimum >= 1 {
                    CardioElevationChart(profile: profile, minimum: minimum, maximum: maximum)
                }

                if !activity.notes.isEmpty {
                    Card {
                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            Text("Notas")
                                .font(.headline)
                            Text(activity.notes)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(Theme.Spacing.m)
        }
        .navigationTitle(activity.kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Editar", systemImage: "pencil") {
                        isEditing = true
                    }
                    Button("Borrar", systemImage: "trash", role: .destructive) {
                        isConfirmingDelete = true
                    }
                } label: {
                    Label("Más opciones", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $isEditing) {
            CardioEditView(activity: activity)
        }
        .confirmationDialog("¿Borrar esta actividad?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Borrar actividad", role: .destructive, action: delete)
        } message: {
            Text("Se borrarán la ruta y las estadísticas. No se puede deshacer.")
        }
        .alert("No se pudo borrar", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var header: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Label(activity.kind.title, systemImage: activity.kind.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.cardio)
                Text(activity.name)
                    .font(.title2.weight(.semibold))
                Text("\(Fmt.shortDate(activity.startedAt)) · \(activity.startedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func delete() {
        modelContext.delete(activity)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        CardioDetailView(activity: PreviewActivity.run)
    }
    .modelContainer(PreviewData.container)
}

/// Actividad de ejemplo para previews, obtenida del contenedor de datos de muestra.
@MainActor
enum PreviewActivity {
    static var run: CardioActivity {
        let context = PreviewData.container.mainContext
        let descriptor = FetchDescriptor<CardioActivity>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        return (try? context.fetch(descriptor).first) ?? CardioActivity(kind: .run, name: "Carrera de muestra")
    }
}
