import Foundation
import CoreGraphics
import Observation

struct Asteroid: Identifiable {
    let id = UUID()
    let card: Card
    let prompt: String
    let answer: String
    let acceptedAnswers: Set<String>
    let x: CGFloat            // 0…1 по ширине поля
    var progress: Double      // 0 — верх, 1 — астероид упал
    let speed: Double         // доля высоты в секунду
    let size: CGFloat
    let spin: Double
    let shapeSeed: UInt64
    var isExploding = false
}

struct GameFeedback: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isHit: Bool
}

/// Игровой цикл мини-игры «Астероиды».
@Observable
final class AsteroidGame {
    enum SubmitResult {
        case hit(Asteroid)
        case miss
        case empty
    }

    private(set) var asteroids: [Asteroid] = []
    private(set) var score = 0
    private(set) var level = 1
    private(set) var streak = 0
    private(set) var bestStreak = 0
    private(set) var lives = 3
    private(set) var destroyed = 0
    private(set) var isGameOver = false
    private(set) var feedback: GameFeedback?
    var isPaused = false
    var direction: StudyDirection

    let maxLives = 3
    private let cards: [Card]

    @ObservationIgnored private var bag: [Card] = []
    @ObservationIgnored private var lastTick: Date?
    @ObservationIgnored private var spawnCountdown: Double = 0.8

    init(cards: [Card], direction: StudyDirection) {
        self.cards = cards
        self.direction = direction
    }

    /// Самый опасный (нижний) астероид — его слово показывается на плашке сверху.
    var target: Asteroid? {
        asteroids.filter { !$0.isExploding }.max { $0.progress < $1.progress }
    }

    private var activeCount: Int { asteroids.filter { !$0.isExploding }.count }
    private var maxSimultaneous: Int { min(1 + level / 2, 4) }
    private var spawnInterval: Double { max(1.4, 4.2 - Double(level) * 0.35) }
    private var fallDuration: Double { max(5.5, 14 - Double(level) * 1.1) }

    // MARK: - Цикл

    func tick(now: Date) {
        defer { lastTick = now }
        guard let last = lastTick, !isPaused, !isGameOver, !cards.isEmpty else { return }
        let dt = min(now.timeIntervalSince(last), 0.1)
        guard dt > 0 else { return }

        spawnCountdown -= dt
        if spawnCountdown <= 0 {
            if activeCount < maxSimultaneous { spawn() }
            spawnCountdown = spawnInterval
        }

        var fallenIDs: Set<UUID> = []
        var fallen: [Asteroid] = []
        for index in asteroids.indices where !asteroids[index].isExploding {
            asteroids[index].progress += asteroids[index].speed * dt
            if asteroids[index].progress >= 1 {
                fallenIDs.insert(asteroids[index].id)
                fallen.append(asteroids[index])
            }
        }
        if !fallen.isEmpty {
            asteroids.removeAll { fallenIDs.contains($0.id) }
            fallen.forEach(registerMiss)
        }
    }

    // MARK: - Ответы

    /// `penalizeMiss = false` используется для автопроверки во время набора текста.
    @discardableResult
    func submit(_ text: String, penalizeMiss: Bool) -> SubmitResult {
        let normalized = AnswerMatcher.normalize(text)
        guard !normalized.isEmpty, !isGameOver else { return .empty }

        let candidates = asteroids.indices.filter {
            !asteroids[$0].isExploding && asteroids[$0].acceptedAnswers.contains(normalized)
        }
        guard let index = candidates.max(by: { asteroids[$0].progress < asteroids[$1].progress }) else {
            if penalizeMiss { streak = 0 }
            return .miss
        }

        asteroids[index].isExploding = true
        let hit = asteroids[index]

        streak += 1
        bestStreak = max(bestStreak, streak)
        destroyed += 1
        let gained = 10 * level + min(streak - 1, 10) * 5
        score += gained
        if destroyed % 8 == 0 { level += 1 }
        showFeedback(GameFeedback(text: "\(hit.prompt) = \(hit.answer)   +\(gained)", isHit: true))

        if activeCount == 0 { spawnCountdown = min(spawnCountdown, 0.7) }

        let id = hit.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.asteroids.removeAll { $0.id == id }
        }
        return .hit(hit)
    }

    func restart() {
        asteroids = []
        score = 0
        level = 1
        streak = 0
        bestStreak = 0
        lives = maxLives
        destroyed = 0
        isGameOver = false
        feedback = nil
        bag = []
        spawnCountdown = 0.8
        lastTick = nil
    }

    // MARK: - Внутреннее

    private func registerMiss(_ asteroid: Asteroid) {
        lives = max(0, lives - 1)
        streak = 0
        showFeedback(GameFeedback(text: "Упущено: \(asteroid.prompt) — \(asteroid.answer)", isHit: false))
        if lives == 0 { isGameOver = true }
    }

    private func showFeedback(_ value: GameFeedback) {
        feedback = value
        let id = value.id
        DispatchQueue.main.asyncAfter(deadline: .now() + (value.isHit ? 1.4 : 2.6)) { [weak self] in
            if self?.feedback?.id == id { self?.feedback = nil }
        }
    }

    private func nextCard() -> Card {
        let onScreen = Set(asteroids.map { ObjectIdentifier($0.card) })
        if bag.isEmpty { bag = cards.shuffled() }
        if let index = bag.firstIndex(where: { !onScreen.contains(ObjectIdentifier($0)) }) {
            return bag.remove(at: index)
        }
        return bag.removeFirst()
    }

    private func spawn() {
        let card = nextCard()
        let answer = card.back(direction)

        var x = CGFloat.random(in: 0.2...0.8)
        if let lastX = asteroids.last?.x, abs(lastX - x) < 0.25 {
            x = lastX > 0.5 ? CGFloat.random(in: 0.2...0.4) : CGFloat.random(in: 0.6...0.8)
        }

        asteroids.append(
            Asteroid(card: card,
                     prompt: card.front(direction),
                     answer: answer,
                     acceptedAnswers: AnswerMatcher.variants(of: answer),
                     x: x,
                     progress: 0,
                     speed: 1 / (fallDuration * Double.random(in: 0.9...1.15)),
                     size: CGFloat.random(in: 92...120),
                     spin: Double.random(in: -120...120),
                     shapeSeed: UInt64.random(in: 1...UInt64.max))
        )
    }
}
