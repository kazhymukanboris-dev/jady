import SwiftUI
import SwiftData

/// Режим «Базовая сортировка»: вправо — «Знаю», влево — «Изучаю».
struct BasicSortView: View {
    let deck: Deck

    @State private var allCards: [Card]
    @State private var queue: [Card]
    @State private var knownCount = 0
    @State private var learningPile: [Card] = []
    @State private var history: [(card: Card, known: Bool)] = []
    @State private var roundTotal: Int
    @State private var isFlipped = false
    @State private var showSettings = false
    @State private var closeAfterSettings = false

    @AppStorage(SettingsKeys.direction) private var directionRaw = StudyDirection.termToDefinition.rawValue
    @AppStorage(SettingsKeys.autoSpeak) private var autoSpeak = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    init(deck: Deck, cards: [Card]) {
        self.deck = deck
        _allCards = State(initialValue: cards)
        _queue = State(initialValue: cards)
        _roundTotal = State(initialValue: cards.count)
    }

    private var direction: StudyDirection {
        StudyDirection(rawValue: directionRaw) ?? .termToDefinition
    }

    private var sortedCount: Int { knownCount + learningPile.count }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                StudyTopBar(title: "\(sortedCount) / \(roundTotal)",
                            subtitle: "Базовая сортировка",
                            onClose: { dismiss() },
                            onSettings: { showSettings = true })
                LinearProgressBar(value: roundTotal == 0 ? 1 : Double(sortedCount) / Double(roundTotal),
                                  color: Theme.hard, height: 8)

                HStack {
                    counter(title: "Изучаю", value: learningPile.count, color: Theme.wrong, leading: true)
                    Spacer()
                    counter(title: "Знаю", value: knownCount, color: Theme.correct, leading: false)
                }

                if let card = queue.first {
                    SwipeableCard(leftLabel: "Изучаю",
                                  rightLabel: "Знаю",
                                  leftColor: Theme.wrong,
                                  rightColor: Theme.correct,
                                  onSwipeLeft: { sort(known: false) },
                                  onSwipeRight: { sort(known: true) }) {
                        FlipCardView(front: card.front(direction),
                                     back: card.back(direction),
                                     frontLanguage: card.frontLanguage(direction),
                                     backLanguage: card.backLanguage(direction),
                                     isFlipped: $isFlipped)
                    }
                    .id(card.persistentModelID)
                    .frame(maxHeight: .infinity)
                    .padding(.vertical, 4)

                    HStack(spacing: 12) {
                        Button { sort(known: false) } label: {
                            Label("Изучаю", systemImage: "xmark")
                        }
                        .buttonStyle(SecondaryButtonStyle(color: Theme.wrong))

                        Button(action: undo) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                                .frame(width: 52, height: 52)
                                .background(Theme.card, in: Circle())
                                .overlay(Circle().strokeBorder(Theme.border))
                        }
                        .buttonStyle(PressableStyle())
                        .disabled(history.isEmpty)
                        .opacity(history.isEmpty ? 0.4 : 1)
                        .accessibilityLabel("Отменить")

                        Button { sort(known: true) } label: {
                            Label("Знаю", systemImage: "checkmark")
                        }
                        .buttonStyle(SecondaryButtonStyle(color: Theme.correct))
                    }
                    .padding(.bottom, 8)
                } else {
                    summary
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .sheet(isPresented: $showSettings, onDismiss: {
            if closeAfterSettings { dismiss() }
        }) {
            StudySettingsSheet(cards: allCards) { closeAfterSettings = true }
        }
        .onAppear(perform: speakIfNeeded)
        .onDisappear { try? modelContext.save() }
    }

    private func counter(title: String, value: Int, color: Color, leading: Bool) -> some View {
        HStack(spacing: 8) {
            if !leading {
                Text(title).font(.subheadline.weight(.semibold))
            }
            Text("\(value)")
                .font(.headline.monospacedDigit())
                .frame(minWidth: 34, minHeight: 30)
                .background(color.opacity(0.14), in: Capsule())
                .contentTransition(.numericText())
            if leading {
                Text(title).font(.subheadline.weight(.semibold))
            }
        }
        .foregroundStyle(color)
        .animation(.spring(response: 0.3), value: value)
    }

    private var summary: some View {
        CompletionView(
            icon: learningPile.isEmpty ? "star.circle.fill" : "checkmark.circle.fill",
            title: learningPile.isEmpty ? "Вы знаете все слова!" : "Сортировка завершена",
            message: learningPile.isEmpty
                ? "Отличный результат. Закрепите знания интервальным повторением."
                : "Повторите слова, которые ещё изучаете, — их осталось \(learningPile.count).",
            stats: [
                (title: "знаю", value: "\(knownCount)", color: Theme.correct),
                (title: "изучаю", value: "\(learningPile.count)", color: Theme.wrong)
            ],
            primaryTitle: learningPile.isEmpty ? "Начать заново" : "Продолжить с изучаемыми (\(learningPile.count))",
            primaryAction: {
                if learningPile.isEmpty { restartAll() } else { continueWithLearning() }
            },
            secondaryTitle: learningPile.isEmpty ? "Закрыть" : "Начать заново",
            secondaryAction: {
                if learningPile.isEmpty { dismiss() } else { restartAll() }
            }
        )
    }

    // MARK: - Логика

    private func sort(known: Bool) {
        guard !queue.isEmpty else { return }
        Haptics.tap()
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            isFlipped = false
            let card = queue.removeFirst()
            card.knownInBasicSort = known
            if known {
                knownCount += 1
            } else {
                learningPile.append(card)
            }
            history.append((card: card, known: known))
        }
        StudyLog.record(in: modelContext)
        speakIfNeeded()
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        if last.known {
            knownCount -= 1
        } else if let index = learningPile.lastIndex(where: { $0 === last.card }) {
            learningPile.remove(at: index)
        }
        isFlipped = false
        queue.insert(last.card, at: 0)
    }

    private func continueWithLearning() {
        queue = learningPile
        learningPile = []
        knownCount = 0
        history = []
        roundTotal = queue.count
        isFlipped = false
        speakIfNeeded()
    }

    private func restartAll() {
        allCards.forEach { $0.knownInBasicSort = false }
        queue = allCards.shuffled()
        learningPile = []
        knownCount = 0
        history = []
        roundTotal = queue.count
        isFlipped = false
        speakIfNeeded()
    }

    private func speakIfNeeded() {
        guard autoSpeak, let card = queue.first else { return }
        SpeechService.shared.speak(card.front(direction), language: card.frontLanguage(direction))
    }
}
