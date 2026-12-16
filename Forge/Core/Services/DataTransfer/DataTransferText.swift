import Foundation

/// Utilidades puras de texto y fecha para importar y exportar. No dependen del actor principal.
nonisolated enum DataTransferText {
    /// Clave de comparación: sin tildes, sin mayúsculas y sin espacios ni signos.
    /// "Press de banca", "press-de-banca" y "PRESS DE BANCA" dan la misma clave.
    static func key(_ value: String) -> String {
        value
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber }
    }

    /// Extrae el objeto JSON de un texto que puede venir envuelto en ```json ... ``` o con explicaciones alrededor.
    static func extractJSONObject(_ text: String) -> String {
        guard let first = text.firstIndex(of: "{"), let last = text.lastIndex(of: "}"), first <= last else {
            return text
        }
        return String(text[first...last])
    }
}

/// Fechas: ISO 8601 (con o sin zona y fracciones), yyyy-MM-dd y el formato de Hevy ("11 Dec 2024, 18:02").
nonisolated enum DataTransferDate {
    /// Decodificador de fechas para `JSONDecoder`.
    static func decodeJSON(_ decoder: any Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        if let date = parse(text) {
            return date
        }
        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "fecha no válida \"\(text)\". Usa ISO 8601 (2026-12-16T18:30:00+01:00) o yyyy-MM-dd"
        )
    }

    static func parse(_ raw: String) -> Date? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: text) {
            return date
        }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let date = plain.date(from: text) {
            return date
        }
        for format in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm", "yyyy-MM-dd"] {
            if let date = makeFormatter(format).date(from: text) {
                return date
            }
        }
        return parseHevy(text)
    }

    /// Formato de fecha de la exportación de Hevy, p. ej. "11 Dec 2024, 18:02".
    static func parseHevy(_ text: String) -> Date? {
        makeFormatter("d MMM yyyy, HH:mm").date(from: text)
    }

    /// Fecha local "yyyy-MM-dd", usada para nombrar la copia de seguridad.
    static func dayString(_ date: Date) -> String {
        makeFormatter("yyyy-MM-dd").string(from: date)
    }

    private static func makeFormatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = format
        formatter.isLenient = false
        return formatter
    }
}
