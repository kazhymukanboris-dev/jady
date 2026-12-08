import Foundation

struct ParsedCard: Identifiable {
    let id = UUID()
    let term: String
    let definition: String
}

enum ImportSeparator: String, CaseIterable, Identifiable {
    case auto, tab, dash, semicolon, comma, equals

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: "Авто"
        case .tab: "Табуляция"
        case .dash: "Тире  -"
        case .semicolon: "Точка с запятой  ;"
        case .comma: "Запятая  ,"
        case .equals: "Равно  ="
        }
    }

    /// Порядок важен: в «Авто» сначала ищем более надёжные разделители,
    /// чтобы «assure - уверять, заверять» не разрезалось по запятой.
    var tokens: [String] {
        switch self {
        case .auto: ["\t", " — ", " – ", " - ", " = ", ";", "=", ","]
        case .tab: ["\t"]
        case .dash: [" — ", " – ", " - ", "—", "–", "-"]
        case .semicolon: [";"]
        case .comma: [","]
        case .equals: ["="]
        }
    }

    var example: String {
        switch self {
        case .auto, .dash: "assure - уверять, заверять\nachieve - достигать"
        case .tab: "assure\tуверять, заверять\nachieve\tдостигать"
        case .semicolon: "assure; уверять, заверять\nachieve; достигать"
        case .comma: "assure, уверять\nachieve, достигать"
        case .equals: "assure = уверять, заверять\nachieve = достигать"
        }
    }
}

enum ImportParser {
    /// Каждая строка — одна карточка: «термин <разделитель> определение».
    static func parse(_ text: String, separator: ImportSeparator) -> [ParsedCard] {
        text.components(separatedBy: .newlines).compactMap { line -> ParsedCard? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return nil }
            for token in separator.tokens {
                guard let range = trimmed.range(of: token) else { continue }
                let term = trimmed[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
                let definition = trimmed[range.upperBound...].trimmingCharacters(in: .whitespaces)
                if !term.isEmpty && !definition.isEmpty {
                    return ParsedCard(term: term, definition: definition)
                }
            }
            return nil
        }
    }
}
