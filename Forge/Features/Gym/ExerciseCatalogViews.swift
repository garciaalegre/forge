import SwiftUI

/// Chips horizontales para filtrar por grupo muscular y por material.
struct ExerciseFilterBar: View {
    @Binding var muscle: MuscleGroup?
    @Binding var equipment: Equipment?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.s) {
                    FilterChip(title: "Todos", isSelected: muscle == nil) { muscle = nil }
                    ForEach(MuscleGroup.allCases) { group in
                        FilterChip(title: group.title, isSelected: muscle == group) {
                            muscle = muscle == group ? nil : group
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.m)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.s) {
                    FilterChip(title: "Todo el material", isSelected: equipment == nil) { equipment = nil }
                    ForEach(Equipment.allCases) { item in
                        FilterChip(title: item.title, isSelected: equipment == item) {
                            equipment = equipment == item ? nil : item
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.m)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
    }
}

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Theme.gym : Theme.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Fila de ejercicio con icono del grupo muscular, material y marca de personalizado.
struct ExerciseRow: View {
    let exercise: Exercise

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: exercise.muscle.symbol)
                .foregroundStyle(Theme.gym)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.body)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var subtitle: String {
        let base = "\(exercise.muscle.title) · \(exercise.equipment.title)"
        return exercise.isCustom ? "\(base) · Personalizado" : base
    }
}
