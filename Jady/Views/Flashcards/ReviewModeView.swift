import SwiftUI
import SwiftData

/// Режим «Обзор»: листание и переворачивание всех карточек.
struct ReviewModeView: View {
    let deck: Deck

    @State private var cards: [Card]
    @State private var index = 0
    @State private var isFlipped = false
    @State private var finished = false
    @State private var showSettings = false
    @State private var closeAfterSettings = false

    @AppStorage(SettingsKeys.direction) private var directionRaw = StudyDirection.termToDefinition.rawValue
    @AppStorage(SettingsKeys.autoSpeak) private var autoSpeak = false
    @Environment(\.dismiss) private var dismiss

    init(deck: Deck, cards: [Card]) {
        self.deck = deck
        _cards = State(initialValue: cards)
    }

    private var direction: StudyDirection {
        StudyDirection(rawValue: directionRaw) ?? .termToDefinition
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                StudyTopBar(title: finished ? "Готово" : "\(index + 1) / \(cards.count)",
                            subtitle: "Обзор",
                            onClose: { dismiss() },
                            onSettings: { showSettings = true })
                LinearProgressBar(value: finished ? 1 : Double(index + 1) / Double(max(cards.count, 1)),
                                  color: Theme.good, height: 8)

                if finished {
                    CompletionView(icon: "rectangle.stack.fill",
                                   title: "Все карточки просмотрены",
                                   message: "Попробуйте интервальное повторение, чтобы закрепить слова надолго.",
                                   primaryTitle: "Начать заново",
                                   primaryAction: { restart(shuffle: false) },
                                   secondaryTitle: "Перемешать и начать",
                                   secondaryAction: { restart(shuffle: true) })
                } else if cards.indices.contains(index) {
                    let card = cards[index]
                    SwipeableCard(onSwipeLeft: { move(by: 1) },
                                  onSwipeRight: { move(by: -1) }) {
                        FlipCardView(front: card.front(direction),
                                     back: card.back(direction),
                                     frontLanguage: card.frontLanguage(direction),
                                     backLanguage: card.backLanguage(direction),
                                     isFlipped: $isFlipped)
                    }
                    .id(card.persistentModelID)
                    .frame(maxHeight: .infinity)
                    .padding(.vertical, 4)

                    controls(for: card)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .sheet(isPresented: $showSettings, onDismiss: {
            if closeAfterSettings { dismiss() }
        }) {
            StudySettingsSheet(cards: cards) { closeAfterSettings = true }
        }
        .onAppear(perform: speakIfNeeded)
    }

    private func controls(for card: Card) -> some View {
        HStack(spacing: 14) {
            circleButton("arrow.left", label: "Назад") { move(by: -1) }
                .opacity(index == 0 ? 0.35 : 1)
                .disabled(index == 0)
            Spacer()
            circleButton("shuffle", label: "Перемешать") { restart(shuffle: true) }
            StarToggle(card: card)
                .background(Theme.card, in: Circle())
                .overlay(Circle().strokeBorder(Theme.border))
            Spacer()
            circleButton("arrow.right", label: "Далее") { move(by: 1) }
        }
        .padding(.bottom, 8)
    }

    private func circleButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 56, height: 56)
                .background(Theme.card, in: Circle())
                .overlay(Circle().strokeBorder(Theme.border))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }

    private func move(by delta: Int) {
        let target = index + delta
        guard target >= 0 else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            isFlipped = false
            if target >= cards.count {
                finished = true
            } else {
                index = target
            }
        }
        speakIfNeeded()
    }

    private func restart(shuffle: Bool) {
        if shuffle { cards.shuffle() }
        index = 0
        isFlipped = false
        finished = false
        speakIfNeeded()
    }

    private func speakIfNeeded() {
        guard autoSpeak, !finished, cards.indices.contains(index) else { return }
        let card = cards[index]
        SpeechService.shared.speak(card.front(direction), language: card.frontLanguage(direction))
    }
}
