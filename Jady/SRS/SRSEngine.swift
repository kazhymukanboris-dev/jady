import Foundation
import SwiftUI

enum SRSPhase: Int, Codable {
    case new = 0
    case learning = 1
    case review = 2
    case relearning = 3
}

enum SRSRating: Int, CaseIterable, Identifiable {
    case again, hard, good, easy

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .again: "На повтор"
        case .hard: "Сложно"
        case .good: "Средне"
        case .easy: "Легко"
        }
    }

    var color: Color {
        switch self {
        case .again: Theme.again
        case .hard: Theme.hard
        case .good: Theme.good
        case .easy: Theme.easy
        }
    }
}

struct SRSState: Equatable {
    var phase: SRSPhase
    var easeFactor: Double
    var intervalDays: Double
    var repetitions: Int
    var lapses: Int
    var learningStep: Int
    var dueDate: Date

    static func fresh(now: Date = .now) -> SRSState {
        SRSState(phase: .new,
                 easeFactor: SRSEngine.initialEase,
                 intervalDays: 0,
                 repetitions: 0,
                 lapses: 0,
                 learningStep: 0,
                 dueDate: now)
    }
}

/// Модифицированный SM-2 (как в Anki): шаги изучения в минутах + экспоненциальные интервалы в днях.
///
/// Новая / изучаемая карточка:
///   • «На повтор» → через 1 мин (шаг сбрасывается)
///   • «Сложно»    → через 5 мин
///   • «Средне»    → через 10 мин; при повторном «Средне» карточка «выпускается» с интервалом 1 день
///   • «Легко»     → сразу выпускается с интервалом 4 дня
/// Карточка на повторении (интервал I, лёгкость EF):
///   • «На повтор» → EF − 0.20, интервал × 0.5, переизучение через 1 мин
///   • «Сложно»    → EF − 0.15, I × 1.2
///   • «Средне»    → I × EF
///   • «Легко»     → EF + 0.15, I × EF × 1.3
/// Каждый новый интервал минимум на 1 день больше предыдущего, EF ≥ 1.3.
enum SRSEngine {
    static let againDelay: TimeInterval = 60
    static let hardDelay: TimeInterval = 5 * 60
    static let goodDelay: TimeInterval = 10 * 60

    static let graduatingInterval: Double = 1
    static let easyInterval: Double = 4

    static let initialEase: Double = 2.5
    static let minimumEase: Double = 1.3
    static let maximumInterval: Double = 36_500

    static let lapseMultiplier: Double = 0.5
    static let hardMultiplier: Double = 1.2
    static let easyBonus: Double = 1.3

    private static let secondsPerDay: TimeInterval = 86_400

    static func schedule(_ state: SRSState, rating: SRSRating, now: Date = .now) -> SRSState {
        var next = state

        switch state.phase {
        case .new, .learning:
            switch rating {
            case .again:
                next.phase = .learning
                next.learningStep = 0
                next.dueDate = now.addingTimeInterval(againDelay)
            case .hard:
                next.phase = .learning
                next.dueDate = now.addingTimeInterval(hardDelay)
            case .good:
                if state.phase == .learning && state.learningStep >= 1 {
                    setReview(&next, interval: graduatingInterval, now: now)
                } else {
                    next.phase = .learning
                    next.learningStep = 1
                    next.dueDate = now.addingTimeInterval(goodDelay)
                }
            case .easy:
                setReview(&next, interval: easyInterval, now: now)
            }

        case .review:
            let interval = max(1, state.intervalDays)
            switch rating {
            case .again:
                next.lapses += 1
                next.easeFactor = max(minimumEase, state.easeFactor - 0.2)
                next.intervalDays = max(1, (interval * lapseMultiplier).rounded())
                next.phase = .relearning
                next.learningStep = 0
                next.dueDate = now.addingTimeInterval(againDelay)
            case .hard:
                next.easeFactor = max(minimumEase, state.easeFactor - 0.15)
                setReview(&next, interval: max(interval + 1, interval * hardMultiplier), now: now)
            case .good:
                setReview(&next, interval: max(interval + 1, interval * state.easeFactor), now: now)
            case .easy:
                next.easeFactor = state.easeFactor + 0.15
                setReview(&next, interval: max(interval + 1, interval * state.easeFactor * easyBonus), now: now)
            }

        case .relearning:
            let interval = max(1, state.intervalDays)
            switch rating {
            case .again:
                next.learningStep = 0
                next.dueDate = now.addingTimeInterval(againDelay)
            case .hard:
                next.dueDate = now.addingTimeInterval(hardDelay)
            case .good:
                setReview(&next, interval: interval, now: now)
            case .easy:
                setReview(&next, interval: interval + 1, now: now)
            }
        }

        return next
    }

    private static func setReview(_ state: inout SRSState, interval: Double, now: Date) {
        let clamped = min(maximumInterval, max(1, interval.rounded()))
        state.phase = .review
        state.intervalDays = clamped
        state.repetitions += 1
        state.learningStep = 0
        state.dueDate = now.addingTimeInterval(clamped * secondsPerDay)
    }

    // MARK: - Подписи интервалов на кнопках

    static func label(for state: SRSState, rating: SRSRating, now: Date = .now) -> String {
        let next = schedule(state, rating: rating, now: now)
        return format(next.dueDate.timeIntervalSince(now))
    }

    static func format(_ seconds: TimeInterval) -> String {
        let minutes = seconds / 60
        if minutes <= 1 { return "≤ 1 мин" }
        if minutes < 60 { return "≤ \(Int(minutes.rounded())) мин" }
        let hours = minutes / 60
        if hours < 24 { return "\(Int(hours.rounded())) ч" }
        let days = Int((hours / 24).rounded())
        if days < 30 { return "\(days) " + RussianPlural.form(days, one: "день", few: "дня", many: "дней") }
        if days < 365 { return "\(Int((Double(days) / 30).rounded())) мес." }
        return "\(Int((Double(days) / 365).rounded())) г."
    }
}
