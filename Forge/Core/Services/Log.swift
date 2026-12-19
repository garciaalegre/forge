import Foundation
import OSLog

/// Loggers unificados de la app. El subsistema es el bundle identifier.
/// Nunca registrar datos personales: solo tipos de error y estados técnicos, marcados `.public` a propósito.
nonisolated enum Log {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "dev.garciaalegre.forge.app"

    /// Arranque y ciclo de vida de la app.
    static let app = Logger(subsystem: subsystem, category: "app")
    /// SwiftData: apertura de la base de datos, guardado y siembra.
    static let data = Logger(subsystem: subsystem, category: "data")
    /// HealthKit: permisos y lectura/escritura de Salud.
    static let health = Logger(subsystem: subsystem, category: "health")
    /// Entrenos en curso, descansos y Live Activity.
    static let workout = Logger(subsystem: subsystem, category: "workout")
}
