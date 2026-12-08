import Foundation
import SwiftData

@Model
final class Card {
    var term: String = ""
    var definition: String = ""
    var isStarred: Bool = false
    var createdAt: Date = Date()
    var position: Int = 0

    // MARK: Интервальное повторение (SM-2)
    var phaseRaw: Int = 0
    var easeFactor: Double = 2.5
    var intervalDays: Double = 0
    var repetitions: Int = 0
    var lapses: Int = 0
    var learningStep: Int = 0
    var dueDate: Date = Date()
    var lastReviewedAt: Date?

    // MARK: Базовая сортировка
    var knownInBasicSort: Bool = false

    var deck: Deck?

    init(term: String, definition: String, position: Int = 0, isStarred: Bool = false) {
        self.term = term
        self.definition = definition
        self.position = position
        self.isStarred = isStarred
        self.createdAt = Date()
        self.dueDate = Date()
    }

    var phase: SRSPhase {
        get { SRSPhase(rawValue: phaseRaw) ?? .new }
        set { phaseRaw = newValue.rawValue }
    }

    var isNew: Bool { phase == .new }

    func isDue(by date: Date) -> Bool {
        phase != .new && dueDate <= date
    }

    var srsState: SRSState {
        get {
            SRSState(phase: phase,
                     easeFactor: easeFactor,
                     intervalDays: intervalDays,
                     repetitions: repetitions,
                     lapses: lapses,
                     learningStep: learningStep,
                     dueDate: dueDate)
        }
        set {
            phase = newValue.phase
            easeFactor = newValue.easeFactor
            intervalDays = newValue.intervalDays
            repetitions = newValue.repetitions
            lapses = newValue.lapses
            learningStep = newValue.learningStep
            dueDate = newValue.dueDate
        }
    }

    func resetProgress() {
        srsState = SRSState.fresh()
        lastReviewedAt = nil
        knownInBasicSort = false
    }
}

// MARK: - Направление перевода

extension Card {
    func front(_ direction: StudyDirection) -> String {
        direction == .termToDefinition ? term : definition
    }

    func back(_ direction: StudyDirection) -> String {
        direction == .termToDefinition ? definition : term
    }

    func frontLanguage(_ direction: StudyDirection) -> String {
        direction == .termToDefinition ? termLanguage : definitionLanguage
    }

    func backLanguage(_ direction: StudyDirection) -> String {
        direction == .termToDefinition ? definitionLanguage : termLanguage
    }

    var termLanguage: String { deck?.termLanguage ?? "en-US" }
    var definitionLanguage: String { deck?.definitionLanguage ?? "ru-RU" }
}
