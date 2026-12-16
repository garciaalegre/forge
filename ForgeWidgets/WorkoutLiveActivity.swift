import ActivityKit
import SwiftUI
import WidgetKit

/// Live Activity del entreno: pantalla de bloqueo y Dynamic Island.
struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            WorkoutLockScreenView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(LiveStyle.background)
                .activitySystemActionForegroundColor(LiveStyle.accent)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.exerciseName)
                            .font(.headline)
                            .lineLimit(1)
                        Text(context.state.setLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    LiveRestOrCount(state: context.state, font: .title3.weight(.bold))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(context.state.targetLabel)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                        LiveActionButtons(state: context.state)
                    }
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(LiveStyle.accent)
            } compactTrailing: {
                LiveRestOrCount(state: context.state, font: .caption.weight(.bold))
            } minimal: {
                if let range = LiveRestRange.range(for: context.state) {
                    Text(timerInterval: range, countsDown: true)
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .frame(maxWidth: 28)
                } else {
                    Image(systemName: "dumbbell.fill")
                        .foregroundStyle(LiveStyle.accent)
                }
            }
            .keylineTint(LiveStyle.accent)
        }
    }
}

// MARK: - Pantalla de bloqueo

private struct WorkoutLockScreenView: View {
    let attributes: WorkoutActivityAttributes
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(attributes.workoutName, systemImage: "dumbbell.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(LiveStyle.accent)
                    .lineLimit(1)
                Spacer()
                Text(attributes.startedAt, style: .timer)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }

            if state.isFinishedAllSets {
                Text("Todas las series completadas")
                    .font(.title3.weight(.bold))
                Text("Termina el entreno en la app para guardarlo.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(state.exerciseName)
                            .font(.title3.weight(.bold))
                            .lineLimit(1)
                        Text("\(state.setLabel) · \(state.targetLabel)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    if LiveRestRange.range(for: state) == nil {
                        Button(intent: CompleteCurrentSetIntent()) {
                            Image(systemName: "checkmark")
                                .font(.title2.weight(.bold))
                                .frame(width: 52, height: 52)
                                .background(LiveStyle.accent, in: Circle())
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Completar serie")
                    }
                }
            }

            if let range = LiveRestRange.range(for: state) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Descanso")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(timerInterval: range, countsDown: true)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                    Spacer()
                    Button(intent: SkipRestIntent()) {
                        Label("Saltar", systemImage: "forward.end.fill")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.white.opacity(0.18), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Saltar descanso")
                }
                ProgressView(timerInterval: range, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(LiveStyle.accent)
            }

            HStack {
                ProgressView(value: Double(state.completedSets), total: Double(max(state.totalSets, 1))) {
                    EmptyView()
                }
                .tint(LiveStyle.accent)
                Text("\(state.completedSets)/\(state.totalSets) series")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .fixedSize()
            }
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}

// MARK: - Dynamic Island

/// Botones de la región expandida: completar serie, o saltar el descanso si está en marcha.
private struct LiveActionButtons: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        if state.isFinishedAllSets {
            EmptyView()
        } else if LiveRestRange.range(for: state) != nil {
            Button(intent: SkipRestIntent()) {
                Label("Saltar", systemImage: "forward.end.fill")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .tint(LiveStyle.accent)
        } else {
            Button(intent: CompleteCurrentSetIntent()) {
                Label("Hecho", systemImage: "checkmark")
                    .font(.caption.weight(.bold))
            }
            .buttonStyle(.borderedProminent)
            .tint(LiveStyle.accent)
        }
    }
}

/// Cuenta atrás del descanso si está en marcha; si no, el progreso de series.
private struct LiveRestOrCount: View {
    let state: WorkoutActivityAttributes.ContentState
    let font: Font

    var body: some View {
        if let range = LiveRestRange.range(for: state) {
            Text(timerInterval: range, countsDown: true)
                .font(font)
                .monospacedDigit()
                .frame(maxWidth: 60)
        } else {
            Text("\(state.completedSets)/\(state.totalSets)")
                .font(font)
                .monospacedDigit()
        }
    }
}

// MARK: - Auxiliares

enum LiveStyle {
    /// Naranja de Forge (#FF5A1F).
    static let accent = Color(red: 1.0, green: 0.353, blue: 0.122)
    static let background = Color.black.opacity(0.85)
}

enum LiveRestRange {
    /// Intervalo de la cuenta atrás, o nil si no hay descanso en curso.
    static func range(for state: WorkoutActivityAttributes.ContentState, now: Date = .now) -> ClosedRange<Date>? {
        guard let end = state.restEndsAt, end > now else { return nil }
        // Inicio del descanso = fin - duración total (incluye los ajustes de ±15 s).
        let start = end.addingTimeInterval(-max(state.restTotalSeconds, 1))
        return start...end
    }
}
