import SwiftData
import SwiftUI

/// Fila de la despensa: nombre, cantidad con unidad, avisos de stock y caducidad, y botones −/+ rápidos.
struct PantryRowView: View {
    let item: PantryItem
    var onEdit: () -> Void = {}
    let onError: (String) -> Void

    @Environment(\.modelContext) private var context

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Button(action: onEdit) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(item.name.isEmpty ? "Sin nombre" : item.name)
                        .font(.headline)
                        .lineLimit(1)
                    Text(QuantityText.format(item.quantity, unit: item.unit))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    badges
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Editar artículo")

            HStack(spacing: Theme.Spacing.s) {
                Button {
                    adjust(by: -1)
                } label: {
                    Image(systemName: "minus")
                }
                .accessibilityLabel("Restar \(item.name)")

                Button {
                    adjust(by: 1)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Sumar \(item.name)")
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.circle)
            .controlSize(.small)
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: Avisos

    @ViewBuilder
    private var badges: some View {
        let days = daysUntilExpiry
        if item.isLow || item.isExpired || item.isExpiringSoon {
            HStack(spacing: Theme.Spacing.xs) {
                if item.isLow {
                    badge("Se acaba", tint: .orange)
                }
                if item.isExpired {
                    badge("Caducado", tint: .red)
                } else if item.isExpiringSoon, let days {
                    badge(days == 0 ? "Caduca hoy" : "Caduca en \(days) \(days == 1 ? "día" : "días")", tint: .orange)
                }
            }
        }
    }

    private func badge(_ title: String, tint: Color) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, Theme.Spacing.s)
            .padding(.vertical, 2)
            .background(tint.opacity(0.15), in: Capsule())
    }

    /// Días naturales hasta la caducidad (0 = hoy). Nil si no tiene fecha.
    private var daysUntilExpiry: Int? {
        guard let expiresAt = item.expiresAt else { return nil }
        let calendar = Calendar.current
        return calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: .now),
            to: calendar.startOfDay(for: expiresAt)
        ).day
    }

    // MARK: Acciones

    private func adjust(by direction: Double) {
        let step = NutritionPlanningMath.step(for: item.unit)
        item.quantity = NutritionPlanningMath.adjusted(item.quantity, by: direction * step)
        item.updatedAt = .now
        do {
            try context.save()
        } catch {
            onError(error.localizedDescription)
        }
    }
}

#Preview {
    let item = (try? PreviewData.container.mainContext.fetch(FetchDescriptor<PantryItem>()))?.first
    List {
        if let item {
            PantryRowView(item: item) { _ in }
        }
    }
    .modelContainer(PreviewData.container)
}
