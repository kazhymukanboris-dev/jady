import Foundation
import UIKit

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }

    var endOfDay: Date {
        Calendar.current.date(byAdding: DateComponents(day: 1, second: -1), to: startOfDay) ?? self
    }
}

enum RussianPlural {
    static func form(_ number: Int, one: String, few: String, many: String) -> String {
        let n10 = abs(number) % 10
        let n100 = abs(number) % 100
        if n10 == 1 && n100 != 11 { return one }
        if (2...4).contains(n10) && !(12...14).contains(n100) { return few }
        return many
    }

    static func words(_ n: Int) -> String {
        "\(n) " + form(n, one: "слово", few: "слова", many: "слов")
    }

    static func cards(_ n: Int) -> String {
        "\(n) " + form(n, one: "карточка", few: "карточки", many: "карточек")
    }

    static func days(_ n: Int) -> String {
        form(n, one: "день", few: "дня", many: "дней")
    }
}

enum Haptics {
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
}

/// Нормализация ответов для тестов с вводом текста.
enum AnswerMatcher {
    static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                                  locale: Locale(identifier: "ru_RU"))
        let characters = folded.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " "
        }
        return String(characters).split(separator: " ").joined(separator: " ")
    }

    /// Все допустимые варианты: «уверять, заверять» → {«уверять заверять», «уверять», «заверять»}.
    static func variants(of answer: String) -> Set<String> {
        var result: Set<String> = []
        let withoutParentheses = answer.replacingOccurrences(of: "\\([^)]*\\)", with: " ", options: .regularExpression)
        for source in [answer, withoutParentheses] {
            result.insert(normalize(source))
            for part in source.components(separatedBy: CharacterSet(charactersIn: ",;/|")) {
                result.insert(normalize(part))
            }
        }
        result.remove("")
        return result
    }
}
