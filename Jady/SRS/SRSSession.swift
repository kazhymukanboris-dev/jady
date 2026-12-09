import Foundation
import Observation

/// Очередь одной сессии интервального повторения.
@Observable
final class SRSSession {
    struct Plan {
        let due: [Card]
        let new: [Card]
    }

    private(set) var queue: [Card]
    let totalCount: Int
    private(set) var completedCount = 0
    private(set) var reviewedCount = 0
    private(set) var ratingStats: [SRSRating: Int] = [:]

    init(cards: [Card], newLimit: Int, now: Date = .now) {
        let plan = SRSSession.plan(for: cards, newLimit: newLimit, now: now)
        let initialQueue = plan.due + plan.new
        totalCount = initialQueue.count
        queue = initialQueue
    }

    var current: Card? { queue.first }
    var isFinished: Bool { queue.isEmpty }
    var progress: Double {
        totalCount == 0 ? 1 : Double(completedCount) / Double(totalCount)
    }

    /// Карточки на повторение (срок — до конца дня) и новые карточки (не больше лимита).
    static func plan(for cards: [Card], newLimit: Int, now: Date = .now) -> Plan {
        let horizon = now.endOfDay
        let due = cards
            .filter { $0.isDue(by: horizon) }
            .sorted { $0.dueDate < $1.dueDate }
        let new = cards
            .filter(\.isNew)
            .sorted { $0.position < $1.position }
            .prefix(max(0, newLimit))
        return Plan(due: due, new: Array(new))
    }

    func answer(_ rating: SRSRating, now: Date = .now) {
        guard !queue.isEmpty else { return }
        let card = queue.removeFirst()
        let updated = SRSEngine.schedule(card.srsState, rating: rating, now: now)
        card.srsState = updated
        card.lastReviewedAt = now
        reviewedCount += 1
        ratingStats[rating, default: 0] += 1

        switch updated.phase {
        case .learning, .relearning:
            // Карточка с коротким шагом (1–10 мин) возвращается в эту же сессию чуть позже.
            let offset: Int
            switch rating {
            case .again: offset = 3
            case .hard: offset = 5
            default: offset = 8
            }
            queue.insert(card, at: min(offset, queue.count))
        case .review, .new:
            completedCount += 1
        }
    }
}
