import Foundation
import Observation

/// Temporizador de descanso basado en la fecha de fin, no en contar ticks,
/// para que siga siendo correcto si la app pasa a segundo plano.
@Observable
final class RestTimer {
    private(set) var endDate: Date?
    /// Duración total del descanso en curso, incluidos los ajustes de ±15 s (para la barra de progreso).
    private(set) var totalSeconds: Double = 0
    /// Se incrementa cada vez que el descanso llega a cero (para la háptica de fin).
    private(set) var finishCount = 0
    /// Aviso al llegar a cero. El controlador lo usa para sincronizar notificación y Live Activity.
    @ObservationIgnored var onFinish: (() -> Void)?

    @ObservationIgnored private var task: Task<Void, Never>?

    var isRunning: Bool { endDate != nil }

    func remaining(at date: Date = .now) -> TimeInterval {
        guard let endDate else { return 0 }
        return max(0, endDate.timeIntervalSince(date))
    }

    func start(seconds: Double, now: Date = .now) {
        guard seconds > 0 else {
            skip()
            return
        }
        endDate = now.addingTimeInterval(seconds)
        totalSeconds = seconds
        schedule()
    }

    /// Reanuda un descanso que ya estaba en marcha (p. ej. tras reabrir la app desde la Live Activity).
    func restore(endDate: Date, totalSeconds: Double, now: Date = .now) {
        guard endDate > now else { return }
        self.endDate = endDate
        self.totalSeconds = max(totalSeconds, 1)
        schedule()
    }

    /// Añade o quita segundos al descanso en curso. Si el resultado ya ha vencido, termina.
    func adjust(by seconds: Double, now: Date = .now) {
        guard let endDate else { return }
        let newEnd = endDate.addingTimeInterval(seconds)
        if newEnd <= now {
            finish()
        } else {
            self.endDate = newEnd
            totalSeconds = max(0, totalSeconds + seconds)
            schedule()
        }
    }

    func skip() {
        task?.cancel()
        task = nil
        endDate = nil
        totalSeconds = 0
    }

    private func schedule() {
        task?.cancel()
        guard let endDate else { return }
        let delay = endDate.timeIntervalSinceNow
        task = Task { [weak self] in
            if delay > 0 {
                try? await Task.sleep(for: .seconds(delay))
            }
            guard !Task.isCancelled, let self else { return }
            self.finish()
        }
    }

    private func finish() {
        task?.cancel()
        task = nil
        endDate = nil
        totalSeconds = 0
        finishCount += 1
        onFinish?()
    }
}
