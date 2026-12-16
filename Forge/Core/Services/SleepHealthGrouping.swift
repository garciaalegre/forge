import Foundation

/// Muestra de sueño de Salud ya traducida a tipos propios (sin HealthKit), para poder testearla.
struct HealthSleepSample: Equatable {
    enum Stage: Equatable {
        case asleep, inBed
    }

    /// UUID de la muestra en Salud.
    let id: String
    let start: Date
    let end: Date
    let stage: Stage
}

/// Noche reconstruida a partir de una o varias muestras de Salud.
struct HealthSleepNight: Equatable, Identifiable {
    /// UUID de la primera muestra de la noche: identificador estable para no importar dos veces.
    let id: String
    let bedtime: Date
    let wakeTime: Date
    /// Huecos de más de 5 minutos dentro de la noche.
    let awakenings: Int
}

/// Agrupa muestras de sueño en noches y descarta las que ya están en Forge. Funciones puras.
enum SleepHealthGrouping {
    /// Muestras separadas por menos de esto pertenecen a la misma noche.
    static let nightGap: TimeInterval = 60 * 60
    /// Un hueco mayor que esto dentro de la noche cuenta como despertar.
    static let awakeningGap: TimeInterval = 5 * 60

    /// Noches a partir de las muestras de dormido. Si una franja solo tiene "en cama" (inBed), se usa como respaldo
    /// siempre que no se solape con una noche de dormido.
    static func nights(from samples: [HealthSleepSample]) -> [HealthSleepNight] {
        let asleep = group(samples.filter { $0.stage == .asleep })
        let inBed = group(samples.filter { $0.stage == .inBed })
        let fallback = inBed.filter { night in
            !asleep.contains { overlaps(night.bedtime, night.wakeTime, $0.bedtime, $0.wakeTime) }
        }
        return (asleep + fallback).sorted { $0.bedtime < $1.bedtime }
    }

    /// Noches que todavía no están en Forge: ni con el mismo identificador de Salud ni solapadas con otra noche.
    /// `existing` son los intervalos de las noches ya guardadas.
    static func importable(
        _ nights: [HealthSleepNight],
        existingHealthIDs: Set<String>,
        existing: [(bedtime: Date, wakeTime: Date)]
    ) -> [HealthSleepNight] {
        nights.filter { night in
            guard !existingHealthIDs.contains(night.id) else { return false }
            return !existing.contains { overlaps(night.bedtime, night.wakeTime, $0.bedtime, $0.wakeTime) }
        }
    }

    /// Dos intervalos se solapan si ninguno termina antes de que empiece el otro.
    static func overlaps(_ aStart: Date, _ aEnd: Date, _ bStart: Date, _ bEnd: Date) -> Bool {
        aStart < bEnd && bStart < aEnd
    }

    private static func group(_ samples: [HealthSleepSample]) -> [HealthSleepNight] {
        var nights: [HealthSleepNight] = []
        var current: (id: String, start: Date, end: Date, awakenings: Int)?

        func finish() {
            guard let night = current, night.end > night.start else { return }
            nights.append(HealthSleepNight(
                id: night.id,
                bedtime: night.start,
                wakeTime: night.end,
                awakenings: night.awakenings
            ))
        }

        for sample in samples.sorted(by: { $0.start < $1.start }) {
            guard var night = current else {
                current = (sample.id, sample.start, sample.end, 0)
                continue
            }
            let gap = sample.start.timeIntervalSince(night.end)
            if gap < nightGap {
                if gap > awakeningGap {
                    night.awakenings += 1
                }
                night.end = max(night.end, sample.end)
                current = night
            } else {
                finish()
                current = (sample.id, sample.start, sample.end, 0)
            }
        }
        finish()
        return nights
    }
}
