import SwiftUI
import SwiftData

struct CardDraft: Identifiable {
    let id = UUID()
    var term = ""
    var definition = ""
}

/// Создание новой колоды (с первыми карточками) или редактирование существующей.
struct DeckEditorView: View {
    let deck: Deck?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var details: String
    @State private var termLanguage: String
    @State private var definitionLanguage: String
    @State private var drafts: [CardDraft]

    init(deck: Deck?) {
        self.deck = deck
        _title = State(initialValue: deck?.title ?? "")
        _details = State(initialValue: deck?.details ?? "")
        _termLanguage = State(initialValue: deck?.termLanguage ?? "en-US")
        _definitionLanguage = State(initialValue: deck?.definitionLanguage ?? "ru-RU")
        _drafts = State(initialValue: deck == nil ? [CardDraft(), CardDraft(), CardDraft()] : [])
    }

    private var isNew: Bool { deck == nil }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Колода") {
                    TextField("Название, например «Английский B1»", text: $title)
                        .font(.headline)
                    TextField("Описание (необязательно)", text: $details, axis: .vertical)
                        .lineLimit(1...4)
                }

                Section {
                    Picker("Язык термина", selection: $termLanguage) {
                        ForEach(LanguageOption.all) { option in
                            Text(option.name).tag(option.code)
                        }
                    }
                    Picker("Язык определения", selection: $definitionLanguage) {
                        ForEach(LanguageOption.all) { option in
                            Text(option.name).tag(option.code)
                        }
                    }
                } header: {
                    Text("Языки для озвучки")
                } footer: {
                    Text("Голоса берутся из системы. Если голоса нет, его можно скачать в Настройках iPhone → Универсальный доступ → Устный контент → Голоса.")
                }

                if isNew {
                    Section {
                        ForEach($drafts) { $draft in
                            VStack(spacing: 8) {
                                TextField("Термин", text: $draft.term)
                                    .font(.headline)
                                    .textInputAutocapitalization(.never)
                                Divider()
                                TextField("Определение", text: $draft.definition)
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { drafts.remove(atOffsets: $0) }

                        Button {
                            withAnimation { drafts.append(CardDraft()) }
                        } label: {
                            Label("Добавить карточку", systemImage: "plus.circle.fill")
                        }
                    } header: {
                        Text("Карточки")
                    } footer: {
                        Text("Пустые строки не сохраняются. Больше слов можно добавить позже или импортировать списком.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(isNew ? "Новая колода" : "Редактирование")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
        .presentationBackground(Theme.background)
    }

    private func save() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDetails = details.trimmingCharacters(in: .whitespacesAndNewlines)

        if let deck {
            deck.title = cleanTitle
            deck.details = cleanDetails
            deck.termLanguage = termLanguage
            deck.definitionLanguage = definitionLanguage
        } else {
            let newDeck = Deck(title: cleanTitle,
                               details: cleanDetails,
                               termLanguage: termLanguage,
                               definitionLanguage: definitionLanguage)
            modelContext.insert(newDeck)

            let validDrafts = drafts.filter {
                !$0.term.trimmingCharacters(in: .whitespaces).isEmpty
                    && !$0.definition.trimmingCharacters(in: .whitespaces).isEmpty
            }
            for (index, draft) in validDrafts.enumerated() {
                let card = Card(term: draft.term.trimmingCharacters(in: .whitespaces),
                                definition: draft.definition.trimmingCharacters(in: .whitespaces),
                                position: index)
                modelContext.insert(card)
                card.deck = newDeck
            }
        }
        try? modelContext.save()
        dismiss()
    }
}
