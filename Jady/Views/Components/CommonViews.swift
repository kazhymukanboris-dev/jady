import SwiftUI

struct SpeakButton: View {
    let text: String
    let language: String
    var size: CGFloat = 17
    var tint: Color = Theme.accent

    var body: some View {
        Button {
            SpeechService.shared.speak(text, language: language)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size * 2.3, height: size * 2.3)
                .background(tint.opacity(0.12), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Озвучить")
    }
}

struct StarToggle: View {
    let card: Card

    var body: some View {
        Button {
            Haptics.tap()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                card.isStarred.toggle()
            }
        } label: {
            Image(systemName: card.isStarred ? "star.fill" : "star")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(card.isStarred ? Theme.star : Theme.textSecondary)
                .scaleEffect(card.isStarred ? 1.1 : 1)
                .frame(width: 40, height: 40)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(card.isStarred ? "Снять отметку" : "Отметить как сложное")
    }
}

struct BadgeView: View {
    let text: String
    var color: Color = Theme.accent

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.13), in: Capsule())
    }
}

struct LinearProgressBar: View {
    let value: Double
    var color: Color = Theme.accent
    var track: Color = Theme.border
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(color)
                    .frame(width: CGFloat(max(0, min(1, value))) * geometry.size.width)
            }
        }
        .frame(height: height)
        .animation(.easeInOut(duration: 0.3), value: value)
    }
}

/// Сегментированный прогресс-бар для раундов «Заучивания».
struct SegmentedProgressBar: View {
    let segments: [Double]
    var color: Color = Theme.correct

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(segments.enumerated()), id: \.offset) { _, value in
                LinearProgressBar(value: value, color: color, height: 8)
            }
        }
    }
}

struct StudyTopBar: View {
    let title: String
    var subtitle: String? = nil
    var tint: Color = Theme.textPrimary
    var buttonFill: Color = Theme.card
    var buttonStroke: Color = Theme.border
    let onClose: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack {
            circleButton(systemName: "xmark", label: "Закрыть", action: onClose)
            Spacer()
            VStack(spacing: 2) {
                Text(title)
                    .font(.headline)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .opacity(0.65)
                        .lineLimit(1)
                }
            }
            Spacer()
            circleButton(systemName: "gearshape.fill", label: "Настройки", action: onSettings)
        }
        .foregroundStyle(tint)
    }

    private func circleButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .bold))
                .frame(width: 42, height: 42)
                .background(buttonFill, in: Circle())
                .overlay(Circle().strokeBorder(buttonStroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(Theme.accent.opacity(0.85))
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .cardSurface(padding: 24)
    }
}

/// Экран завершения режима.
struct CompletionView: View {
    let icon: String
    let title: String
    let message: String
    var stats: [(title: String, value: String, color: Color)] = []
    let primaryTitle: String
    let primaryAction: () -> Void
    var secondaryTitle: String? = nil
    var secondaryAction: (() -> Void)? = nil

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 64, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .scaleEffect(appeared ? 1 : 0.4)
                .opacity(appeared ? 1 : 0)
            Text(title)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            if !stats.isEmpty {
                HStack(spacing: 10) {
                    ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                        VStack(spacing: 4) {
                            Text(stat.value)
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(stat.color)
                            Text(stat.title)
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(stat.color.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
            Spacer()
            VStack(spacing: 12) {
                Button(primaryTitle, action: primaryAction)
                    .buttonStyle(PrimaryButtonStyle())
                if let secondaryTitle, let secondaryAction {
                    Button(secondaryTitle, action: secondaryAction)
                        .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
        .onAppear {
            Haptics.success()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { appeared = true }
        }
    }
}
