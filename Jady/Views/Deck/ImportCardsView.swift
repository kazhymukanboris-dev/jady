import SwiftUI
import SwiftData
import UIKit

/// Импорт слов списком: одна строка — одна карточка.
struct ImportCardsView: View {
    let deck: Deck

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var separator: ImportSeparator = .auto

    private var parsed: [ParsedCard] {
        ImportParser.parse(text, separator: separator)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Разделитель", selection: $separator) {
                        ForEach(ImportSeparator.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                } footer: {
                    Text("Каждая строка — одна карточка: термин, разделитель, определение. Списки из Quizlet (через табуляцию) тоже подходят.")
                }

                Section("Текст") {
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text(separator.example)
                                .font(.body.monospaced())
                                .foregroundStyle(Theme.textSecondary.opacity(0.6))
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $text)
                            .font(.body.monospaced())
                            .frame(minHeight: 180)
                            .scrollContentBackground(.hidden)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    Button {
                        if let clipboard = UIPasteboard.general.string {
                            text = clipboard
                        }
                    } label: {
                        Label("Вставить из буфера обмена", systemImage: "doc.on.clipboard")
                    }
                }

                Section("Предпросмотр · \(parsed.count)") {
                    if parsed.isEmpty {
                        Text("Пока ничего не распознано")
                            .foregroundStyle(Theme.textSecondary)
                    } else {
                        ForEach(parsed.prefix(100)) { item in
                            HStack(alignment: .top) {
                                Text(item.term)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer(minLength: 12)
                                Text(item.definition)
                                    .foregroundStyle(Theme.textSecondary)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                        if parsed.count > 100 {
                            Text("…и ещё \(parsed.count - 100)")
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Импорт списком")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Добавить \(parsed.count)") { importCards() }
                        .fontWeight(.semibold)
                        .disabled(parsed.isEmpty)
                }
            }
        }
        .presentationBackground(Theme.background)
    }

    private func importCards() {
        let start = deck.nextPosition
        for (index, item) in parsed.enumerated() {
            let card = Card(term: item.term, definition: item.definition, position: start + index)
            modelContext.insert(card)
            card.deck = deck
        }
        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
