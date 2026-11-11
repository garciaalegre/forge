import SwiftUI

/// Chips horizontales para filtrar el feed por tipo de actividad. Nil significa "todas".
struct CardioKindFilter: View {
    @Binding var selection: CardioKind?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.s) {
                chip(title: "Todas", symbol: "square.grid.2x2", kind: nil)
                ForEach(CardioKind.allCases) { kind in
                    chip(title: kind.title, symbol: kind.symbol, kind: kind)
                }
            }
            .padding(.vertical, Theme.Spacing.xs)
        }
    }

    private func chip(title: String, symbol: String, kind: CardioKind?) -> some View {
        let selected = selection == kind
        return Button {
            withAnimation(.snappy) { selection = kind }
        } label: {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(selected ? Color.white : Color.primary)
                .padding(.horizontal, Theme.Spacing.m)
                .padding(.vertical, Theme.Spacing.s)
                .background(selected ? Theme.cardio : Theme.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var selection: CardioKind? = .run
    CardioKindFilter(selection: $selection)
        .padding()
}
