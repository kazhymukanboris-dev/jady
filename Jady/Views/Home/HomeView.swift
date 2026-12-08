import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Deck.createdAt, order: .reverse) private var decks: [Deck]
    @Query(sort: \StudyDay.date) private var studyDays: [StudyDay]

    @State private var searchText = ""
    @State private var showNewDeck = false
    @State private var deckToDelete: Deck?

    private var filteredDecks: [Deck] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return decks }
        return decks.filter { deck in
            deck.title.localizedCaseInsensitiveContains(query)
                || deck.details.localizedCaseInsensitiveContains(query)
                || deck.cards.contains {
                    $0.term.localizedCaseInsensitiveContains(query)
                        || $0.definition.localizedCaseInsensitiveContains(query)
                }
        }
    }

    private var dueToday: Int {
        decks.reduce(0) { $0 + $1.dueCount() }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if searchText.isEmpty {
                        DailyProgressCard(
                            streak: StudyLog.streak(days: studyDays),
                            dueToday: dueToday,
                            reviewedToday: StudyLog.reviewedToday(days: studyDays),
                            week: StudyLog.weekActivity(days: studyDays)
                        )
                    }

                    HStack(alignment: .firstTextBaseline) {
                        Text(searchText.isEmpty ? "Мои колоды" : "Результаты поиска")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text("\(filteredDecks.count)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }

                    if filteredDecks.isEmpty {
                        if searchText.isEmpty {
                            EmptyStateView(icon: "rectangle.stack.badge.plus",
                                           title: "Создайте первую колоду",
                                           message: "Добавьте слова вручную или импортируйте готовый список.",
                                           actionTitle: "Новая колода",
                                           action: { showNewDeck = true })
                        } else {
                            EmptyStateView(icon: "magnifyingglass",
                                           title: "Ничего не найдено",
                                           message: "Попробуйте другой запрос.")
                        }
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredDecks) { deck in
                                NavigationLink(value: deck) {
                                    DeckRowView(deck: deck)
                                }
                                .buttonStyle(PressableStyle())
                                .contextMenu {
                                    Button(role: .destructive) {
                                        deckToDelete = deck
                                    } label: {
                                        Label("Удалить колоду", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Колоды")
            .searchable(text: $searchText,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Поиск по колодам и словам")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewDeck = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Theme.accent, in: Circle())
                    }
                    .accessibilityLabel("Новая колода")
                }
            }
            .navigationDestination(for: Deck.self) { deck in
                DeckDetailView(deck: deck)
            }
            .sheet(isPresented: $showNewDeck) {
                DeckEditorView(deck: nil)
            }
            .confirmationDialog("Удалить колоду?",
                                isPresented: Binding(get: { deckToDelete != nil },
                                                     set: { if !$0 { deckToDelete = nil } }),
                                titleVisibility: .visible,
                                presenting: deckToDelete) { deck in
                Button("Удалить «\(deck.title)»", role: .destructive) {
                    modelContext.delete(deck)
                    try? modelContext.save()
                }
            } message: { _ in
                Text("Все карточки и прогресс будут удалены.")
            }
        }
    }
}

// MARK: - Виджет ежедневного прогресса

struct DailyProgressCard: View {
    let streak: Int
    let dueToday: Int
    let reviewedToday: Int
    let week: [(date: Date, active: Bool)]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Сегодня", systemImage: "sun.max.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                Spacer()
                Text(Date.now.formatted(.dateTime.day().month(.wide).weekday(.wide)))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }

            HStack(spacing: 10) {
                stat(icon: "flame.fill", color: Theme.accent,
                     value: streak, caption: "\(RussianPlural.days(streak)) подряд")
                stat(icon: "rectangle.stack.fill", color: Theme.good,
                     value: dueToday, caption: "на повторение")
                stat(icon: "checkmark.seal.fill", color: Theme.easy,
                     value: reviewedToday, caption: "ответов сегодня")
            }

            HStack(spacing: 0) {
                ForEach(Array(week.enumerated()), id: \.offset) { index, day in
                    VStack(spacing: 6) {
                        Text(day.date.formatted(.dateTime.weekday(.abbreviated)))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(Theme.textSecondary)
                        ZStack {
                            Circle()
                                .fill(day.active ? Theme.accent : Theme.border.opacity(0.6))
                            if day.active {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: 28, height: 28)
                        .overlay(
                            Circle()
                                .strokeBorder(index == week.count - 1 ? Theme.accent : .clear, lineWidth: 2)
                                .padding(-3)
                        )
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .cardSurface(padding: 18)
    }

    private func stat(icon: String, color: Color, value: Int, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(color)
            Text("\(value)")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .contentTransition(.numericText())
            Text(caption)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Строка колоды

struct DeckRowView: View {
    let deck: Deck

    var body: some View {
        let due = deck.dueCount()
        HStack(spacing: 14) {
            Text(String(deck.title.prefix(1)).uppercased())
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.accent)
                .frame(width: 52, height: 52)
                .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(deck.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("\(RussianPlural.words(deck.cards.count)) · \(LanguageOption.shortName(for: deck.termLanguage)) → \(LanguageOption.shortName(for: deck.definitionLanguage))")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                LinearProgressBar(value: deck.mastery, color: Theme.easy, height: 4)
                    .padding(.top, 2)
            }

            Spacer(minLength: 4)

            if due > 0 {
                BadgeView(text: "\(due)", color: Theme.accent)
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.textSecondary)
        }
        .cardSurface(padding: 14)
        .contentShape(Rectangle())
    }
}
