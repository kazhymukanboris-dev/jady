import SwiftUI
import SwiftData

/// Режим «Заучивание»: тесты по раундам с 4 вариантами ответа.
struct LearnModeView: View {
    let deck: Deck

    @State private var session: LearnSession
    @State private var phase: AnswerPhase = .idle
    @State private var selectedID: PersistentIdentifier?
    @State private var showSettings = false
    @State private var closeAfterSettings = false

    @AppStorage(SettingsKeys.direction) private var directionRaw = StudyDirection.termToDefinition.rawValue
    @AppStorage(SettingsKeys.autoSpeak) private var autoSpeak = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let cards: [Card]

    enum AnswerPhase {
        case idle, correct, wrong
    }

    init(deck: Deck, cards: [Card]) {
        self.deck = deck
        self.cards = cards
        _session = State(initialValue: LearnSession(cards: cards))
    }

    private var direction: StudyDirection {
        StudyDirection(rawValue: directionRaw) ?? .termToDefinition
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                StudyTopBar(title: "Раунд \(session.roundIndex + 1)",
                            subtitle: "Заучивание · \(session.masteredInRound) из \(session.currentRoundSize)",
                            onClose: { dismiss() },
                            onSettings: { showSettings = true })
                SegmentedProgressBar(segments: session.segmentProgress, color: Theme.correct)

                switch session.stage {
                case .question:
                    if let question = session.question {
                        questionView(question)
                    }
                case .roundComplete:
                    CompletionView(icon: "flag.checkered",
                                   title: "Раунд \(session.roundIndex + 1) пройден!",
                                   message: "Вы выучили \(RussianPlural.words(session.currentRoundSize)). Впереди раунд \(session.roundIndex + 2) из \(session.rounds.count).",
                                   stats: [
                                       (title: "точность", value: "\(session.accuracy)%", color: Theme.correct),
                                       (title: "ошибок", value: "\(session.mistakes)", color: Theme.wrong)
                                   ],
                                   primaryTitle: "Продолжить",
                                   primaryAction: {
                                       session.startNextRound()
                                       speakIfNeeded()
                                   })
                case .finished:
                    CompletionView(icon: "trophy.fill",
                                   title: "Все слова выучены!",
                                   message: "Вы прошли \(session.rounds.count) \(RussianPlural.form(session.rounds.count, one: "раунд", few: "раунда", many: "раундов")).",
                                   stats: [
                                       (title: "слов", value: "\(cards.count)", color: Theme.accent),
                                       (title: "точность", value: "\(session.accuracy)%", color: Theme.correct),
                                       (title: "ошибок", value: "\(session.mistakes)", color: Theme.wrong)
                                   ],
                                   primaryTitle: "Пройти заново",
                                   primaryAction: {
                                       session.restart()
                                       speakIfNeeded()
                                   },
                                   secondaryTitle: "Закрыть",
                                   secondaryAction: { dismiss() })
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

    // MARK: - Вопрос

    private func questionView(_ question: LearnSession.Question) -> some View {
        let prompt = question.card.front(direction)
        return VStack(alignment: .leading, spacing: 14) {
            if phase == .wrong {
                wrongBanner
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(direction == .termToDefinition ? "Термин" : "Определение")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    SpeakButton(text: prompt, language: question.card.frontLanguage(direction), size: 15)
                }
                Text(prompt)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
            }
            .cardSurface(padding: 18)

            Text(phase == .wrong ? "Правильный ответ отмечен пунктиром" : "Выберите правильный ответ")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)

            VStack(spacing: 10) {
                ForEach(question.options) { option in
                    OptionButton(text: option.back(direction),
                                 style: optionStyle(option, correct: question.card)) {
                        choose(option, in: question)
                    }
                }
            }

            Spacer(minLength: 0)

            if phase == .wrong {
                Button("Продолжить") { advance(correct: false) }
                    .buttonStyle(PrimaryButtonStyle())
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if phase == .correct {
                Label("Отлично!", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.correct)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: phase)
    }

    private var wrongBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "arrow.uturn.backward.circle.fill")
                .font(.title2)
                .foregroundStyle(Theme.wrong)
            VStack(alignment: .leading, spacing: 4) {
                Text("Попробуйте еще раз")
                    .font(.headline)
                    .foregroundStyle(Theme.wrong)
                Text("Не волнуйтесь, со временем вы все освоите! Это слово вернётся в конце раунда.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Theme.wrong.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.wrong.opacity(0.3), lineWidth: 1)
        )
    }

    private func optionStyle(_ option: Card, correct: Card) -> OptionButton.Style {
        switch phase {
        case .idle:
            return .normal
        case .correct:
            return option === correct ? .correct : .dimmed
        case .wrong:
            if option === correct { return .revealCorrect }
            if option.persistentModelID == selectedID { return .wrong }
            return .dimmed
        }
    }

    // MARK: - Логика

    private func choose(_ option: Card, in question: LearnSession.Question) {
        guard phase == .idle else { return }
        selectedID = option.persistentModelID
        StudyLog.record(in: modelContext)

        if option === question.card {
            Haptics.success()
            phase = .correct
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                advance(correct: true)
            }
        } else {
            Haptics.error()
            phase = .wrong
        }
    }

    private func advance(correct: Bool) {
        guard phase != .idle else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            session.answer(correct: correct)
            phase = .idle
            selectedID = nil
        }
        try? modelContext.save()
        speakIfNeeded()
    }

    private func speakIfNeeded() {
        guard autoSpeak, let card = session.question?.card else { return }
        SpeechService.shared.speak(card.front(direction), language: card.frontLanguage(direction))
    }
}

struct OptionButton: View {
    enum Style {
        case normal, correct, wrong, revealCorrect, dimmed
    }

    let text: String
    let style: Style
    let action: () -> Void

    private var icon: (name: String, color: Color)? {
        switch style {
        case .correct, .revealCorrect: return (name: "checkmark.circle.fill", color: Theme.correct)
        case .wrong: return (name: "xmark.circle.fill", color: Theme.wrong)
        case .normal, .dimmed: return nil
        }
    }

    private var fill: Color {
        switch style {
        case .correct: Theme.correct.opacity(0.1)
        case .wrong: Theme.wrong.opacity(0.08)
        case .revealCorrect: Theme.correct.opacity(0.06)
        case .normal, .dimmed: Theme.card
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(text)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                if let icon {
                    Image(systemName: icon.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(icon.color)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(border)
            .opacity(style == .dimmed ? 0.5 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }

    @ViewBuilder
    private var border: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        switch style {
        case .normal, .dimmed:
            shape.strokeBorder(Theme.border, lineWidth: 1.5)
        case .correct:
            shape.strokeBorder(Theme.correct, lineWidth: 2)
        case .wrong:
            shape.strokeBorder(Theme.wrong, lineWidth: 2)
        case .revealCorrect:
            shape.strokeBorder(Theme.correct, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
        }
    }
}
