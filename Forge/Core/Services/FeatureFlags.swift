import Foundation

/// Interruptores de funciones que todavía no están terminadas.
///
/// Regla: una función a medias no se muestra como si funcionara; aparece como "Próximamente".
///
/// Las compilaciones de Debug se instalan desde Xcode en el iPhone del desarrollador, así que
/// `DEBUG` por sí solo NO activa nada. Para probar una función inacabada en Debug, añade el
/// argumento de lanzamiento en el esquema de Xcode (Edit Scheme > Run > Arguments):
///
///     -enableUnfinishedFeatures YES
///
/// En Release (App Store, TestFlight) los flags están siempre desactivados, aunque el argumento exista.
nonisolated enum FeatureFlags {
    /// Clave de UserDefaults. Los argumentos de lanzamiento `-clave valor` la rellenan automáticamente.
    static let unfinishedFeaturesKey = "enableUnfinishedFeatures"

    /// Análisis de fotos de comida con IA. Hoy solo existe un analizador simulado.
    static var foodPhotoAnalysis: Bool {
        unfinishedFeaturesEnabled
    }

    private static var unfinishedFeaturesEnabled: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: unfinishedFeaturesKey)
        #else
        return false
        #endif
    }
}
