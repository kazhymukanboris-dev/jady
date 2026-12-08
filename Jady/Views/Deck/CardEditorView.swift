import SwiftUI
import SwiftData

struct CardEditorView: View {
    let deck: Deck
    let card: Card?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var term: String
    @State private var definition: String
    @State private var isStarred: Bool
    @State private var addedCount = 0
    @FocusState private var termFocused: Bool

    init(deck: Deck, card: Card?) {
        self.deck = deck
        self.card = card
        _term = State(initialValue: card?.term ?? "")
        _definition = State(initialValue: card?.definition ?? "")
        _isStarred = State(initialValue: card?.isStarred ?? false)
    }

    private var canSave: Bool {
        !term.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !definition.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Термин · \(LanguageOption.shortName(for: deck.termLanguage))") {
                    HStack {
                        TextField("Например, assure", text: $term, axis: .vertical)
                            .font(.title3.weight(.semibold))
                            .textInputAutocapitalization(.never)
                            .focused($termFocused)
                        SpeakButton(text: term, language: deck.termLanguage, size: 14)
                    }
                }
                Section("Определение · \(LanguageOption.shortName(for: deck.definitionLanguage))") {
                    HStack {
                        TextField("Например, уверять, заверять", text: $definition, axis: .vertical)
                            .font(.title3)
                        SpeakButton(text: definition, language: deck.definitionLanguage, size: 14)
                    }
                }
                Section {
                    Toggle(isOn: $isStarred) {
                        Label("Сложное слово", systemImage: "star.fill")
                    }
                    .tint(Theme.star)
                } footer: {
                    Text("Отмеченные слова можно учить отдельно с помощью фильтра «★».")
                }

                if card == nil {
                    Section {
                        Button {
                            saveNew()
                            term = ""
                            definition = ""
                            isStarred = false
                            termFocused = true
                        } label: {
                            Label("Сохранить и добавить ещё", systemImage: "plus.circle")
                        }
                        .disabled(!canSave)
                    } footer: {
                        if addedCount > 0 {
                            Text("Добавлено: \(RussianPlural.words(addedCount))")
                        }
                    }
                } else {
                    Section {
                        Button(role: .destructive) {
                            deleteCard()
                        } label: {
                            Label("Удалить слово", systemImage: "trash")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(card == nil ? "Новое слово" : "Редактирование")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(card == nil && addedCount > 0 ? "Готово" : "Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        if let card {
                            card.term = term.trimmingCharacters(in: .whitespacesAndNewlines)
                            card.definition = definition.trimmingCharacters(in: .whitespacesAndNewlines)
                            card.isStarred = isStarred
                            try? modelContext.save()
                        } else {
                            saveNew()
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
            .onAppear {
                if card == nil { termFocused = true }
            }
        }
        .presentationBackground(Theme.background)
    }

    private func saveNew() {
        guard canSave else { return }
        let newCard = Card(term: term.trimmingCharacters(in: .whitespacesAndNewlines),
                           definition: definition.trimmingCharacters(in: .whitespacesAndNewlines),
                           position: deck.nextPosition,
                           isStarred: isStarred)
        modelContext.insert(newCard)
        newCard.deck = deck
        try? modelContext.save()
        addedCount += 1
    }

    private func deleteCard() {
        guard let card else { return }
        let context = modelContext
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            context.delete(card)
            try? context.save()
        }
    }
}
