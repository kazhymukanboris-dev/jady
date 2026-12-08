import SwiftUI

enum FlashcardMode: CaseIterable, Identifiable {
    case review, basicSort, spaced

    var id: Self { self }

    var title: String {
        switch self {
        case .review: "Обзор"
        case .basicSort: "Базовая сортировка"
        case .spaced: "Сортировка с интервальным повторением"
        }
    }

    var subtitle: String {
        switch self {
        case .review: "Просто листайте и переворачивайте все карточки."
        case .basicSort: "Свайп вправо — «Знаю», влево — «Изучаю». Быстро отделите знакомые слова."
        case .spaced: "Научный метод: карточки возвращаются именно тогда, когда вы начинаете их забывать."
        }
    }

    var icon: String {
        switch self {
        case .review: "rectangle.stack"
        case .basicSort: "arrow.left.arrow.right"
        case .spaced: "calendar.badge.clock"
        }
    }

    var color: Color {
        switch self {
        case .review: Theme.good
        case .basicSort: Theme.hard
        case .spaced: Theme.accent
        }
    }
}

/// Шторка «Выбор сортировки карточки».
struct StudyModePickerSheet: View {
    let onSelect: (FlashcardMode) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Выбор сортировки карточки")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Theme.textSecondary.opacity(0.5))
                }
                .accessibilityLabel("Закрыть")
            }
            .padding(.bottom, 4)

            ForEach(FlashcardMode.allCases) { mode in
                Button {
                    Haptics.tap()
                    onSelect(mode)
                } label: {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(mode.color)
                            .frame(width: 46, height: 46)
                            .background(mode.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(mode.title)
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                                .multilineTextAlignment(.leading)
                            Text(mode.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            if mode == .spaced {
                                BadgeView(text: "Рекомендуем")
                                    .padding(.top, 2)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .cardSurface(padding: 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.fraction(0.7), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
        .presentationCornerRadius(28)
    }
}

/// Модальное окно «План интервального повторения на сегодня».
struct SRSPlanSheet: View {
    let dueCount: Int
    let newCount: Int
    @Binding var newLimit: Int
    let onStart: () -> Void

    private var isEmpty: Bool { dueCount + newCount == 0 }

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .padding(.top, 8)

            Text("План интервального повторения на сегодня")
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                counter(title: "Карточки для повторения", value: dueCount,
                        icon: "arrow.triangle.2.circlepath", color: Theme.good)
                counter(title: "Новые карточки", value: newCount,
                        icon: "sparkles", color: Theme.accent)
            }

            Stepper(value: $newLimit, in: 5...100, step: 5) {
                Text("Лимит новых: \(newLimit)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
            }
            .cardSurface(padding: 12)

            if isEmpty {
                Text("На сегодня всё повторено! Возвращайтесь завтра — алгоритм сам напомнит, какие слова пора освежить.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Spacer(minLength: 0)

            Button("Начать", action: onStart)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isEmpty)
                .opacity(isEmpty ? 0.45 : 1)
        }
        .padding(22)
        .presentationDetents([.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
        .presentationCornerRadius(28)
    }

    private func counter(title: String, value: Int, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(color)
            Text("\(value)")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .contentTransition(.numericText())
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(color.opacity(0.25), lineWidth: 1)
        )
    }
}
