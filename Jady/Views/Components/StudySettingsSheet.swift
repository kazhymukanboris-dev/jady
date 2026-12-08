import SwiftUI
import SwiftData

/// Настройки, доступные в каждом режиме (шестерёнка).
struct StudySettingsSheet: View {
    let cards: [Card]
    var showsNewCardsLimit: Bool = false
    var onReset: (() -> Void)? = nil

    @AppStorage(SettingsKeys.direction) private var directionRaw = StudyDirection.termToDefinition.rawValue
    @AppStorage(SettingsKeys.autoSpeak) private var autoSpeak = false
    @AppStorage(SettingsKeys.newCardsPerDay) private var newCardsPerDay = 20
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Направление перевода") {
                    Picker("Направление", selection: $directionRaw) {
                        ForEach(StudyDirection.allCases) { direction in
                            Text(direction.title).tag(direction.rawValue)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    Toggle(isOn: $autoSpeak) {
                        Label("Автоозвучка", systemImage: "speaker.wave.2.fill")
                    }
                    .tint(Theme.accent)
                } footer: {
                    Text("Слово произносится автоматически при появлении новой карточки.")
                }

                if showsNewCardsLimit {
                    Section("Интервальное повторение") {
                        Stepper(value: $newCardsPerDay, in: 5...100, step: 5) {
                            Text("Новых карточек за сессию: \(newCardsPerDay)")
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        confirmReset = true
                    } label: {
                        Label("Сбросить прогресс", systemImage: "arrow.counterclockwise")
                    }
                } footer: {
                    Text("Обнулит интервалы повторения и результаты сортировки (\(RussianPlural.cards(cards.count))).")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .confirmationDialog("Сбросить прогресс?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Сбросить", role: .destructive) {
                    cards.forEach { $0.resetProgress() }
                    try? modelContext.save()
                    onReset?()
                    dismiss()
                }
            } message: {
                Text("Это действие нельзя отменить.")
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Theme.background)
        .presentationCornerRadius(28)
    }
}
