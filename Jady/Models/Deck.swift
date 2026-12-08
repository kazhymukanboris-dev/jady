import Foundation
import SwiftData

@Model
final class Deck {
    var title: String = ""
    var details: String = ""
    var createdAt: Date = Date()
    /// BCP-47 код языка термина (для озвучки), например "en-US".
    var termLanguage: String = "en-US"
    /// BCP-47 код языка определения, например "ru-RU".
    var definitionLanguage: String = "ru-RU"

    @Relationship(deleteRule: .cascade, inverse: \Card.deck)
    var cards: [Card] = []

    init(title: String,
         details: String = "",
         termLanguage: String = "en-US",
         definitionLanguage: String = "ru-RU") {
        self.title = title
        self.details = details
        self.termLanguage = termLanguage
        self.definitionLanguage = definitionLanguage
        self.createdAt = Date()
    }

    var sortedCards: [Card] {
        cards.sorted {
            $0.position == $1.position ? $0.createdAt < $1.createdAt : $0.position < $1.position
        }
    }

    var starredCount: Int { cards.filter(\.isStarred).count }
    var newCount: Int { cards.filter { $0.phase == .new }.count }
    var learningCount: Int { cards.filter { $0.phase == .learning || $0.phase == .relearning }.count }
    var masteredCount: Int { cards.filter { $0.phase == .review }.count }

    var mastery: Double {
        cards.isEmpty ? 0 : Double(masteredCount) / Double(cards.count)
    }

    var nextPosition: Int { (cards.map(\.position).max() ?? -1) + 1 }

    /// Карточки, которые нужно повторить до конца дня.
    func dueCount(on date: Date = .now) -> Int {
        let horizon = date.endOfDay
        return cards.filter { $0.isDue(by: horizon) }.count
    }
}
