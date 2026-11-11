import SwiftUI

/// Tarjeta del feed: tipo, nombre, fecha, miniatura de la ruta y métricas principales.
struct CardioActivityCard: View {
    let activity: CardioActivity

    var body: some View {
        let metric = CardioFormat.paceOrSpeed(
            kind: activity.kind,
            distanceMeters: activity.distanceMeters,
            durationSeconds: activity.durationSeconds
        )

        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                HStack {
                    Label(activity.kind.title, systemImage: activity.kind.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.cardio)
                    Spacer()
                    Text("\(Fmt.relative(activity.startedAt)), \(activity.startedAt.formatted(date: .omitted, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .center, spacing: Theme.Spacing.m) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Text(activity.name)
                            .font(.headline)
                            .lineLimit(2)
                        HStack(alignment: .top) {
                            metricColumn(title: "Distancia", value: Fmt.distance(activity.distanceMeters), unit: nil)
                            metricColumn(title: metric.title, value: metric.value, unit: metric.unit)
                            metricColumn(title: "Tiempo", value: Fmt.duration(activity.durationSeconds), unit: nil)
                        }
                    }
                    CardioRouteThumbnail(points: activity.route)
                        .frame(width: 96, height: 96)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func metricColumn(title: String, value: String, unit: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(Theme.figure(.body))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let unit {
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    CardioActivityCard(
        activity: CardioActivity(
            kind: .run,
            name: "Rodaje por el Retiro",
            startedAt: .now.addingTimeInterval(-86400),
            durationSeconds: 1910,
            distanceMeters: 5230,
            kcal: 340
        )
    )
    .padding()
}
