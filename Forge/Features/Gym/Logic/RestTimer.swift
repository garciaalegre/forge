import Foundation
import Observation

/// Temporizador de descanso basado en la fecha de fin, no en contar ticks,
/// para que siga siendo correcto si la app pasa a segundo plano.
@Observable
final class RestTimer {
    private(set) var endDate: Date?
    /// Se incrementa cada vez que el descanso llega a cero (para la háptica de fin).
    private(set) var finishCount = 0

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
            schedule()
        }
    }

    func skip() {
        task?.cancel()
        task = nil
        endDate = nil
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
        finishCount += 1
    }
}
