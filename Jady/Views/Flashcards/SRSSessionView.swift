import SwiftUI
import SwiftData

/// Экран карточек в режиме интервального повторения.
struct SRSSessionView: View {
    let deck: Deck

    @State private var session: SRSSession
    @State private var isFlipped = false
    @State private var showSettings = false
    @State private var closeAfterSettings = false

    @AppStorage(SettingsKeys.direction) private var directionRaw = StudyDirection.termToDefinition.rawValue
    @AppStorage(SettingsKeys.autoSpeak) private var autoSpeak = false
    @AppStorage(SettingsKeys.srsTutorialShown) private var tutorialShown = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    init(deck: Deck, cards: [Card], newLimit: Int) {
        self.deck = deck
        _session = State(initialValue: SRSSession(cards: cards, newLimit: newLimit))
    }

    private var direction: StudyDirection {
        StudyDirection(rawValue: directionRaw) ?? .termToDefinition
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                StudyTopBar(title: "\(session.completedCount) / \(session.totalCount)",
                            subtitle: "Интервальное повторение",
                            onClose: { dismiss() },
                            onSettings: { showSettings = true })
                LinearProgressBar(value: session.progress, color: Theme.accent, height: 8)

                if let card = session.current {
                    SwipeableCard(leftLabel: "На повтор",
                                  rightLabel: "Средне",
                                  leftColor: Theme.again,
                                  rightColor: Theme.good,
                                  onSwipeLeft: { rate(.again) },
                                  onSwipeRight: { rate(.good) }) {
                        FlipCardView(front: card.front(direction),
                                     back: card.back(direction),
                                     frontLanguage: card.frontLanguage(direction),
                                     backLanguage: card.backLanguage(direction),
                                     badge: card.isNew ? "Новое" : nil,
                                     isFlipped: $isFlipped)
                    }
                    .id(card.persistentModelID)
                    .frame(maxHeight: .infinity)
                    .padding(.vertical, 4)

                    ratingButtons(for: card)
                        .frame(height: 70)
                } else {
                    completion
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)

            if !tutorialShown && session.current != nil {
                SwipeTutorialOverlay {
                    withAnimation(.easeOut(duration: 0.25)) { tutorialShown = true }
                }
                .transition(.opacity)
            }
        }
        .sheet(isPresented: $showSettings, onDismiss: {
            if closeAfterSettings { dismiss() }
        }) {
            StudySettingsSheet(cards: deck.sortedCards, showsNewCardsLimit: true) {
                closeAfterSettings = true
            }
        }
        .onAppear(perform: speakCurrentIfNeeded)
        .onDisappear { try? modelContext.save() }
    }

    // MARK: - Кнопки оценки

    private func ratingButtons(for card: Card) -> some View {
        let state = card.srsState
        return ZStack {
            Text("Нажмите на карточку, чтобы увидеть ответ")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .opacity(isFlipped ? 0 : 1)

            HStack(spacing: 8) {
                ForEach(SRSRating.allCases) { rating in
                    Button {
                        rate(rating)
                    } label: {
                        VStack(spacing: 4) {
                            Text(rating.title)
                                .font(.subheadline.weight(.bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text(SRSEngine.label(for: state, rating: rating))
                                .font(.caption.weight(.medium))
                                .monospacedDigit()
                                .opacity(0.8)
                        }
                        .foregroundStyle(rating.color)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(rating.color.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(rating.color.opacity(0.55), lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .opacity(isFlipped ? 1 : 0)
            .offset(y: isFlipped ? 0 : 16)
            .allowsHitTesting(isFlipped)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isFlipped)
    }

    private var completion: some View {
        CompletionView(
            icon: session.totalCount == 0 ? "checkmark.seal.fill" : "party.popper.fill",
            title: session.totalCount == 0 ? "На сегодня всё!" : "Отличная работа!",
            message: session.totalCount == 0
                ? "Нет карточек для повторения. Возвращайтесь завтра."
                : "Вы прошли план на сегодня. Алгоритм сам напомнит, когда пора повторить.",
            stats: [
                (title: "ответов", value: "\(session.reviewedCount)", color: Theme.accent),
                (title: "легко + средне", value: "\(session.ratingStats[.easy, default: 0] + session.ratingStats[.good, default: 0])", color: Theme.easy),
                (title: "на повтор", value: "\(session.ratingStats[.again, default: 0])", color: Theme.again)
            ],
            primaryTitle: "Готово",
            primaryAction: { dismiss() }
        )
    }

    // MARK: - Логика

    private func rate(_ rating: SRSRating) {
        Haptics.tap()
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            isFlipped = false
            session.answer(rating)
        }
        StudyLog.record(in: modelContext)
        try? modelContext.save()
        speakCurrentIfNeeded()
    }

    private func speakCurrentIfNeeded() {
        guard autoSpeak, let card = session.current else { return }
        SpeechService.shared.speak(card.front(direction), language: card.frontLanguage(direction))
    }
}

/// Подсказка-обучение при первом входе.
struct SwipeTutorialOverlay: View {
    let onDismiss: () -> Void
    @State private var animate = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.background)
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.border))
                        .frame(width: 90, height: 120)
                        .rotationEffect(.degrees(animate ? 8 : -8))
                        .offset(x: animate ? 34 : -34)
                    Image(systemName: "hand.point.up.left.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Theme.accent)
                        .offset(x: animate ? 50 : -18, y: 52)
                }
                .frame(height: 170)

                Text("Как оценивать карточки")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)

                VStack(alignment: .leading, spacing: 12) {
                    tip(icon: "hand.tap.fill", color: Theme.accent, text: "Нажмите на карточку, чтобы перевернуть её")
                    tip(icon: "arrow.left", color: Theme.again, text: "Свайп влево — «На повтор»")
                    tip(icon: "arrow.right", color: Theme.good, text: "Свайп вправо — «Средне»")
                    tip(icon: "square.grid.2x2.fill", color: Theme.hard, text: "Или выберите одну из 4 кнопок под карточкой")
                }

                Button("Понятно", action: onDismiss)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 4)
            }
            .padding(24)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(24)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }

    private func tip(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.12), in: Circle())
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
        }
    }
}
