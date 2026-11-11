import SwiftUI
import SwiftData

/// Detalle de ejercicio: récords, evolución y sesiones en las que aparece.
struct ExerciseDetailView: View {
    let exercise: Exercise
    @Query(
        filter: #Predicate<WorkoutSession> { $0.endedAt != nil },
        sort: \WorkoutSession.endedAt,
        order: .reverse
    )
    private var sessions: [WorkoutSession]
    @State private var isEditing = false

    var body: some View {
        let bests = GymMath.bests(for: exercise, history: sessions)
        let points = GymMath.points(for: exercise, history: sessions)
        let performed = sessions.filter { session in
            session.exercises.contains { $0.exercise === exercise }
        }

        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                infoCard
                LazyVGrid(columns: columns, spacing: Theme.Spacing.m) {
                    recordTile("Mayor peso", kg: bests.heaviest?.weightKg, symbol: "trophy.fill", tint: Theme.gym)
                    recordTile("Mejor 1RM est.", kg: bests.bestOneRepMax?.oneRepMax, symbol: "medal.fill", tint: Theme.progress)
                    recordTile(
                        "Mayor volumen",
                        kg: bests.maxSessionVolumeKg > 0 ? bests.maxSessionVolumeKg : nil,
                        symbol: "chart.bar.fill",
                        tint: Theme.cardio
                    )
                }
                ExerciseChartsView(points: points)
                historySection(performed)
            }
            .padding(Theme.Spacing.m)
        }
        .background(Theme.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if exercise.isCustom {
                Button("Editar") { isEditing = true }
            }
        }
        .sheet(isPresented: $isEditing) {
            NavigationStack {
                ExerciseEditorView(exercise: exercise)
            }
        }
    }

    private var columns: [GridItem] {
        [GridItem(.flexible(), spacing: Theme.Spacing.m), GridItem(.flexible(), spacing: Theme.Spacing.m)]
    }

    private var infoCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Label("\(exercise.muscle.title) · \(exercise.equipment.title)", systemImage: exercise.muscle.symbol)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if !exercise.notes.isEmpty {
                    Text(exercise.notes)
                        .font(.body)
                }
            }
        }
    }

    private func recordTile(_ title: String, kg: Double?, symbol: String, tint: Color) -> some View {
        StatTile(
            title: title,
            value: kg.map { GymMath.formatNumber($0) } ?? "—",
            unit: kg == nil ? nil : "kg",
            symbol: symbol,
            tint: tint
        )
    }

    private func historySection(_ performed: [WorkoutSession]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionHeader("Sesiones")
            if performed.isEmpty {
                Text("Aún no has entrenado este ejercicio.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(performed, id: \.id) { session in
                NavigationLink {
                    SessionDetailView(session: session)
                } label: {
                    ExerciseHistoryRow(session: session, exercise: exercise)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Fila de una sesión con las series de este ejercicio.
private struct ExerciseHistoryRow: View {
    let session: WorkoutSession
    let exercise: Exercise

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack {
                    Text(session.startedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tertiary)
                }
                Text(setsText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var setsText: String {
        session.exercises
            .filter { $0.exercise === exercise }
            .flatMap { $0.sortedSets.filter(\.isCompleted) }
            .map { GymMath.setLabel(weightKg: $0.weightKg, reps: $0.reps) }
            .joined(separator: " · ")
    }
}

#Preview {
    NavigationStack {
        ExerciseDetailView(exercise: (try? PreviewData.container.mainContext.fetch(FetchDescriptor<Exercise>()))?.first ?? Exercise(name: "Press de banca"))
    }
    .modelContainer(PreviewData.container)
}
