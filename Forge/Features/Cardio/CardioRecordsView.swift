import SwiftData
import SwiftUI

/// Récords personales: distancia máxima, mejor ritmo (>= 1 km) y mejores tiempos en 1, 5 y 10 km.
struct CardioRecordsView: View {
    @Query(sort: \CardioActivity.startedAt, order: .reverse) private var activities: [CardioActivity]

    private var inputs: [CardioRecordInput] {
        activities.map { activity in
            CardioRecordInput(entry: CardioEntry(activity), splits: CardioMath.splits(for: activity.route))
        }
    }

    private var bests: CardioPersonalBests {
        CardioStats.personalBests(inputs)
    }

    private var activityByID: [UUID: CardioActivity] {
        Dictionary(activities.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var body: some View {
        ScrollView {
            if activities.isEmpty {
                EmptyStateView(
                    title: "Sin récords todavía",
                    symbol: "trophy",
                    message: "Registra actividades para ver tus mejores marcas."
                )
                .frame(minHeight: 360)
            } else {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    distanceSection
                    timesSection
                }
                .padding(Theme.Spacing.m)
            }
        }
        .navigationTitle("Récords")
    }

    private var distanceSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionHeader("Distancia y ritmo")
            if let longest = bests.longest, longest.distanceMeters > 0 {
                recordRow(
                    title: "Mayor distancia",
                    value: Fmt.distance(longest.distanceMeters),
                    symbol: "ruler",
                    entry: longest
                )
            }
            if let fastest = bests.fastest {
                recordRow(
                    title: "Mejor ritmo medio (≥ 1 km)",
                    value: "\(CardioFormat.paceValue(fastest.paceSecondsPerKm)) /km",
                    symbol: "speedometer",
                    entry: fastest
                )
            }
            if bests.longest == nil && bests.fastest == nil {
                Text("Aún no hay actividades con distancia.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var timesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionHeader("Mejores tiempos")
            ForEach([1, 5, 10], id: \.self) { kilometers in
                if let best = bests.bestTimes[kilometers], let entry = entry(for: best.activityID) {
                    recordRow(
                        title: "Mejor \(kilometers) km",
                        value: Fmt.duration(best.seconds),
                        symbol: "stopwatch",
                        entry: entry
                    )
                }
            }
            if bests.bestTimes.isEmpty {
                Text("Los tiempos salen de kilómetros completos con GPS. Las actividades manuales no cuentan aquí.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func entry(for id: UUID) -> CardioEntry? {
        activityByID[id].map(CardioEntry.init)
    }

    @ViewBuilder
    private func recordRow(title: String, value: String, symbol: String, entry: CardioEntry) -> some View {
        if let activity = activityByID[entry.id] {
            NavigationLink(value: activity) {
                recordCard(title: title, value: value, symbol: symbol, entry: entry)
            }
            .buttonStyle(.plain)
        } else {
            recordCard(title: title, value: value, symbol: symbol, entry: entry)
        }
    }

    private func recordCard(title: String, value: String, symbol: String, entry: CardioEntry) -> some View {
        Card {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(Theme.cardio)
                    .frame(width: 40)
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(value)
                        .font(Theme.figure(.title2))
                    Text("\(entry.kind.title) · \(Fmt.shortDate(entry.startedAt))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        CardioRecordsView()
    }
    .modelContainer(PreviewData.container)
}
