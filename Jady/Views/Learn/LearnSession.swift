import Foundation
import Observation

/// Логика режима «Заучивание»: колода делится на раунды, ошибочные слова уходят в конец раунда.
@Observable
final class LearnSession {
    struct Question {
        let card: Card
        let options: [Card]
    }

    enum Stage {
        case question, roundComplete, finished
    }

    private let allCards: [Card]
    private let roundSize: Int

    private(set) var rounds: [[Card]] = []
    private(set) var roundIndex = 0
    private(set) var queue: [Card] = []
    private(set) var masteredInRound = 0
    private(set) var mistakes = 0
    private(set) var answered = 0
    private(set) var question: Question?

    init(cards: [Card], roundSize: Int = 7) {
        self.allCards = cards
        self.roundSize = max(1, roundSize)
        buildRounds()
    }

    var stage: Stage {
        if question != nil { return .question }
        return hasNextRound ? .roundComplete : .finished
    }

    var hasNextRound: Bool { roundIndex + 1 < rounds.count }

    var currentRoundSize: Int {
        rounds.indices.contains(roundIndex) ? rounds[roundIndex].count : 0
    }

    var segmentProgress: [Double] {
        rounds.indices.map { index -> Double in
            if index < roundIndex { return 1 }
            if index > roundIndex { return 0 }
            let size = rounds[index].count
            return size == 0 ? 0 : Double(masteredInRound) / Double(size)
        }
    }

    var accuracy: Int {
        answered == 0 ? 100 : Int((Double(answered - mistakes) / Double(answered) * 100).rounded())
    }

    func restart() {
        buildRounds()
    }

    func startNextRound() {
        guard hasNextRound else { return }
        startRound(roundIndex + 1)
    }

    func answer(correct: Bool) {
        guard !queue.isEmpty else { return }
        let card = queue.removeFirst()
        answered += 1
        if correct {
            masteredInRound += 1
        } else {
            mistakes += 1
            queue.append(card)          // ошибка → слово возвращается в конец текущего раунда
        }
        makeQuestion()
    }

    // MARK: - Внутреннее

    private func buildRounds() {
        let shuffled = allCards.shuffled()
        rounds = stride(from: 0, to: shuffled.count, by: roundSize).map {
            Array(shuffled[$0..<min($0 + roundSize, shuffled.count)])
        }
        mistakes = 0
        answered = 0
        startRound(0)
    }

    private func startRound(_ index: Int) {
        roundIndex = index
        masteredInRound = 0
        queue = rounds.indices.contains(index) ? rounds[index].shuffled() : []
        makeQuestion()
    }

    private func makeQuestion() {
        guard let card = queue.first else {
            question = nil
            return
        }
        let distractors = allCards
            .filter { $0 !== card && $0.term != card.term && $0.definition != card.definition }
            .shuffled()
            .prefix(3)
        question = Question(card: card, options: ([card] + distractors).shuffled())
    }
}
