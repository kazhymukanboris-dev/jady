import Foundation
import SwiftData

/// Демо-колоды при первом запуске, чтобы сразу можно было попробовать все режимы.
enum SampleData {
    static func seed(into context: ModelContext) {
        let verbs = Deck(title: "English B1: глаголы",
                         details: "Частые глаголы для повседневного общения",
                         termLanguage: "en-US",
                         definitionLanguage: "ru-RU")
        context.insert(verbs)

        let verbWords: [(String, String, Bool)] = [
            ("assure", "уверять, заверять", true),
            ("achieve", "достигать", false),
            ("acquire", "приобретать", true),
            ("admit", "признавать", false),
            ("avoid", "избегать", false),
            ("borrow", "брать взаймы", false),
            ("convince", "убеждать", true),
            ("deny", "отрицать", false),
            ("deserve", "заслуживать", false),
            ("encourage", "поощрять, ободрять", false),
            ("expand", "расширять", false),
            ("hesitate", "колебаться, сомневаться", true),
            ("imply", "подразумевать", true),
            ("insist", "настаивать", false),
            ("maintain", "поддерживать, сохранять", false),
            ("obtain", "получать", false),
            ("persuade", "уговаривать", false),
            ("pursue", "преследовать, добиваться", true),
            ("refuse", "отказываться", false),
            ("require", "требовать", false),
            ("withdraw", "снимать (деньги), отзывать", false)
        ]
        for (index, word) in verbWords.enumerated() {
            let card = Card(term: word.0, definition: word.1, position: index, isStarred: word.2)
            context.insert(card)
            card.deck = verbs
        }

        let travel = Deck(title: "Путешествия",
                          details: "Аэропорт, отель и дорога",
                          termLanguage: "en-US",
                          definitionLanguage: "ru-RU")
        context.insert(travel)

        let travelWords: [(String, String)] = [
            ("boarding pass", "посадочный талон"),
            ("luggage", "багаж"),
            ("departure", "отправление"),
            ("arrival", "прибытие"),
            ("delay", "задержка"),
            ("reservation", "бронирование"),
            ("sightseeing", "осмотр достопримечательностей"),
            ("customs", "таможня"),
            ("round trip", "поездка туда и обратно"),
            ("check out", "выезжать из отеля")
        ]
        for (index, word) in travelWords.enumerated() {
            let card = Card(term: word.0, definition: word.1, position: index)
            context.insert(card)
            card.deck = travel
        }

        try? context.save()
    }
}
