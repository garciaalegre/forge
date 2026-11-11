import SwiftData
import SwiftUI

/// Logros en orden cronológico inverso, agrupados por mes.
struct AchievementsView: View {
    @Query(sort: \Achievement.date, order: .reverse) private var achievements: [Achievement]

    private struct MonthSection: Identifiable {
        let month: Date
        let items: [Achievement]

        var id: Date { month }
    }

    private var sections: [MonthSection] {
        let calendar = ProgressMath.calendar
        let grouped = Dictionary(grouping: achievements) { achievement in
            calendar.dateInterval(of: .month, for: achievement.date)?.start ?? achievement.date
        }
        return grouped.keys
            .sorted(by: >)
            .map { MonthSection(month: $0, items: grouped[$0] ?? []) }
    }

    var body: some View {
        Group {
            if achievements.isEmpty {
                EmptyStateView(
                    title: "Sin logros todavía",
                    symbol: "medal.fill",
                    message: "Récords personales, rachas, objetivos de peso y tiradas largas aparecerán aquí."
                )
            } else {
                List {
                    ForEach(sections) { section in
                        Section(ProgressFormat.monthTitle(section.month)) {
                            ForEach(section.items) { achievement in
                                AchievementRow(achievement: achievement)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Logros")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AchievementRow: View {
    let achievement: Achievement

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: achievement.kind.symbol)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(Theme.progress.gradient, in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(achievement.title)
                    .font(.headline)
                Text(achievement.detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(achievement.kind.title) · \(Fmt.shortDate(achievement.date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        AchievementsView()
    }
    .modelContainer(PreviewData.container)
}
