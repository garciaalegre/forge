import Foundation

/// Parser CSV propio (RFC 4180 razonable): comillas, comas y saltos de línea dentro de comillas, `""` como comilla escapada.
nonisolated enum CSVParser {
    /// Devuelve filas de celdas. Ignora las líneas completamente vacías.
    static func parse(_ text: String) -> [[String]] {
        var source = Array(text)
        if source.first == "\u{FEFF}" {
            source.removeFirst()
        }

        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var index = 0

        while index < source.count {
            let character = source[index]
            if inQuotes {
                if character == "\"" {
                    if index + 1 < source.count, source[index + 1] == "\"" {
                        field.append("\"")
                        index += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(character)
                }
            } else {
                switch character {
                case "\"":
                    inQuotes = true
                case ",":
                    row.append(field)
                    field = ""
                case "\n", "\r\n", "\r":
                    row.append(field)
                    rows.append(row)
                    row = []
                    field = ""
                default:
                    field.append(character)
                }
            }
            index += 1
        }

        if !field.isEmpty || !row.isEmpty {
            row.append(field)
            rows.append(row)
        }
        return rows.filter { !($0.count == 1 && $0[0].trimmingCharacters(in: .whitespaces).isEmpty) }
    }
}
