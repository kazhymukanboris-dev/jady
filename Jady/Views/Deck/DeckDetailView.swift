import SwiftUI
import SwiftData

struct DeckDetailView: View {
    let deck: Deck

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKeys.newCardsPerDay) private var newCardsPerDay = 20

    @State private var starredOnly = false
    @State private var activeSheet: DeckSheet?
    @State private var pendingAction: PendingAction?
    @State private var activeCover: StudyCover?
    @State private var editingCard: Card?
    @State private var alertMessage: String?
    @State private var showDeleteConfirm = false
    @State private var showResetConfirm = false

    enum DeckSheet: Identifiable {
        case modePicker, srsPlan, editDeck, addCard, importCards
        var id: Self { self }
    }

    enum StudyCover: Identifiable {
        case review, basicSort, spaced, learn, asteroids
        var id: Self { self }
    }

    enum PendingAction {
        case sheet(DeckSheet)
        case cover(StudyCover)
    }

    private var studyCards: [Card] {
        let all = deck.sortedCards
        return starredOnly ? all.filter(\.isStarred) : all
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                starredToggle
                modeButtons
                progressStats
                wordsSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(deck.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarMenu }
        .sheet(item: $activeSheet, onDismiss: runPendingAction) { sheet in
            sheetContent(sheet)
        }
        .sheet(item: $editingCard) { card in
            CardEditorView(deck: deck, card: card)
        }
        .fullScreenCover(item: $activeCover) { cover in
            coverContent(cover)
        }
        .alert("Не получается начать",
               isPresented: Binding(get: { alertMessage != nil },
                                    set: { if !$0 { alertMessage = nil } })) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
        .confirmationDialog("Удалить колоду?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Удалить", role: .destructive) { deleteDeck() }
        } message: {
            Text("Все \(RussianPlural.cards(deck.cards.count)) и прогресс будут удалены.")
        }
        .confirmationDialog("Сбросить прогресс?", isPresented: $showResetConfirm, titleVisibility: .visible) {
            Button("Сбросить", role: .destructive) {
                deck.cards.forEach { $0.resetProgress() }
                try? modelContext.save()
            }
        } message: {
            Text("Все карточки колоды снова станут новыми.")
        }
    }

    // MARK: - Секции

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(deck.title)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            if !deck.details.isEmpty {
                Text(deck.details)
                    .font(.body)
                    .foregroundStyle(Theme.textSecondary)
            }
            HStack(spacing: 8) {
                BadgeView(text: RussianPlural.words(deck.cards.count))
                BadgeView(text: "\(LanguageOption.shortName(for: deck.termLanguage)) → \(LanguageOption.shortName(for: deck.definitionLanguage))",
                          color: Theme.good)
            }
            .padding(.top, 2)
        }
        .padding(.top, 8)
    }

    private var starredToggle: some View {
        Toggle(isOn: $starredOnly.animation(.easeInOut)) {
            HStack(spacing: 10) {
                Image(systemName: "star.fill")
                    .foregroundStyle(Theme.star)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Изучать только отмеченные ★")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Отмечено: \(deck.starredCount)")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .tint(Theme.accent)
        .cardSurface(padding: 14)
    }

    private var modeButtons: some View {
        VStack(spacing: 12) {
            ModeButton(icon: "rectangle.on.rectangle.angled",
                       title: "Карточки",
                       subtitle: "Обзор, сортировка, интервальное повторение",
                       color: Theme.accent) {
                startFlashcards()
            }
            ModeButton(icon: "brain.head.profile",
                       title: "Заучивание",
                       subtitle: "Тесты по раундам с вариантами ответа",
                       color: Theme.good) {
                start(.learn)
            }
            ModeButton(icon: "sparkles",
                       title: "Астероиды",
                       subtitle: "Успейте ввести перевод до падения",
                       color: Theme.hard) {
                start(.asteroids)
            }
        }
    }

    private var progressStats: some View {
        HStack(spacing: 10) {
            statPill(title: "Новые", value: deck.newCount, color: Theme.textSecondary)
            statPill(title: "Изучаются", value: deck.learningCount, color: Theme.hard)
            statPill(title: "Выучено", value: deck.masteredCount, color: Theme.easy)
        }
    }

    private func statPill(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var wordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(starredOnly ? "Отмеченные слова" : "Слова")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("\(studyCards.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Button {
                    activeSheet = .importCards
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 15, weight: .bold))
                        .frame(width: 36, height: 36)
                        .background(Theme.card, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.border))
                }
                .accessibilityLabel("Импорт списком")
                Button {
                    activeSheet = .addCard
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Theme.accent, in: Circle())
                }
                .accessibilityLabel("Добавить слово")
            }
            .foregroundStyle(Theme.accent)

            if studyCards.isEmpty {
                if starredOnly {
                    EmptyStateView(icon: "star",
                                   title: "Нет отмеченных слов",
                                   message: "Нажмите ☆ рядом со сложным словом, чтобы добавить его сюда.")
                } else {
                    EmptyStateView(icon: "text.badge.plus",
                                   title: "В колоде пока нет слов",
                                   message: "Добавьте слова по одному или вставьте список.",
                                   actionTitle: "Импортировать список",
                                   action: { activeSheet = .importCards })
                }
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(studyCards) { card in
                        CardRowView(card: card)
                            .onTapGesture { editingCard = card }
                            .contextMenu {
                                Button {
                                    editingCard = card
                                } label: {
                                    Label("Редактировать", systemImage: "pencil")
                                }
                                Button {
                                    card.isStarred.toggle()
                                } label: {
                                    Label(card.isStarred ? "Снять отметку" : "Отметить ★",
                                          systemImage: card.isStarred ? "star.slash" : "star")
                                }
                                Button(role: .destructive) {
                                    modelContext.delete(card)
                                    try? modelContext.save()
                                } label: {
                                    Label("Удалить", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button { activeSheet = .editDeck } label: {
                    Label("Редактировать колоду", systemImage: "pencil")
                }
                Button { activeSheet = .addCard } label: {
                    Label("Добавить слово", systemImage: "plus")
                }
                Button { activeSheet = .importCards } label: {
                    Label("Импорт списком", systemImage: "square.and.arrow.down")
                }
                Divider()
                Button { showResetConfirm = true } label: {
                    Label("Сбросить прогресс", systemImage: "arrow.counterclockwise")
                }
                Button(role: .destructive) { showDeleteConfirm = true } label: {
                    Label("Удалить колоду", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 18, weight: .semibold))
            }
        }
    }

    // MARK: - Навигация по режимам

    @ViewBuilder
    private func sheetContent(_ sheet: DeckSheet) -> some View {
        switch sheet {
        case .modePicker:
            StudyModePickerSheet { mode in
                switch mode {
                case .review: pendingAction = .cover(.review)
                case .basicSort: pendingAction = .cover(.basicSort)
                case .spaced: pendingAction = .sheet(.srsPlan)
                }
                activeSheet = nil
            }
        case .srsPlan:
            let plan = SRSSession.plan(for: studyCards, newLimit: newCardsPerDay)
            SRSPlanSheet(dueCount: plan.due.count,
                         newCount: plan.new.count,
                         newLimit: $newCardsPerDay) {
                pendingAction = .cover(.spaced)
                activeSheet = nil
            }
        case .editDeck:
            DeckEditorView(deck: deck)
        case .addCard:
            CardEditorView(deck: deck, card: nil)
        case .importCards:
            ImportCardsView(deck: deck)
        }
    }

    @ViewBuilder
    private func coverContent(_ cover: StudyCover) -> some View {
        switch cover {
        case .review:
            ReviewModeView(deck: deck, cards: studyCards)
        case .basicSort:
            BasicSortView(deck: deck, cards: studyCards)
        case .spaced:
            SRSSessionView(deck: deck, cards: studyCards, newLimit: newCardsPerDay)
        case .learn:
            LearnModeView(deck: deck, cards: studyCards)
        case .asteroids:
            AsteroidsGameView(deck: deck, cards: studyCards)
        }
    }

    /// Шторки нельзя показывать одну поверх другой, поэтому следующий экран
    /// открывается только после закрытия текущей шторки.
    private func runPendingAction() {
        guard let action = pendingAction else { return }
        pendingAction = nil
        switch action {
        case .sheet(let sheet): activeSheet = sheet
        case .cover(let cover): activeCover = cover
        }
    }

    private func validateCards(minimum: Int) -> Bool {
        let count = studyCards.count
        if count == 0 {
            alertMessage = starredOnly
                ? "Нет отмеченных слов. Отметьте сложные слова звёздочкой ★ или выключите фильтр."
                : "В колоде пока нет слов. Добавьте их вручную или импортируйте списком."
            return false
        }
        if count < minimum {
            alertMessage = "Для этого режима нужно минимум \(RussianPlural.words(minimum))."
            return false
        }
        return true
    }

    private func startFlashcards() {
        guard validateCards(minimum: 1) else { return }
        activeSheet = .modePicker
    }

    private func start(_ cover: StudyCover) {
        guard validateCards(minimum: cover == .learn ? 2 : 1) else { return }
        activeCover = cover
    }

    private func deleteDeck() {
        let target = deck
        let context = modelContext
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            context.delete(target)
            try? context.save()
        }
    }
}

// MARK: - Вспомогательные вью

struct ModeButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .cardSurface(padding: 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

struct CardRowView: View {
    let card: Card

    private var phaseColor: Color {
        switch card.phase {
        case .new: Theme.border
        case .learning, .relearning: Theme.hard
        case .review: Theme.easy
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Capsule()
                .fill(phaseColor)
                .frame(width: 4, height: 36)
            VStack(alignment: .leading, spacing: 4) {
                Text(card.term)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(card.definition)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 4)
            SpeakButton(text: card.term, language: card.termLanguage, size: 13)
            StarToggle(card: card)
        }
        .cardSurface(padding: 12)
        .contentShape(Rectangle())
    }
}
