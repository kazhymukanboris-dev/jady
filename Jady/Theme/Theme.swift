import SwiftUI

/// Палитра «Песок и терракота».
enum Theme {
    static let background = Color(hex: 0xF7EFE5)
    static let card = Color(hex: 0xFFFBF6)
    static let border = Color(hex: 0xE8D9C6)
    static let accent = Color(hex: 0xC2593A)
    static let textPrimary = Color(hex: 0x3A2418)
    static let textSecondary = Color(hex: 0x9C806B)

    static let correct = Color(hex: 0x5E9B5A)
    static let wrong = Color(hex: 0xD14B32)
    static let star = Color(hex: 0xE09A3E)

    // Кнопки оценки интервального повторения
    static let again = Color(hex: 0xC2593A)
    static let hard = Color(hex: 0xD98A2B)
    static let good = Color(hex: 0x4F87A0)
    static let easy = Color(hex: 0x5E9B5A)

    // Космос для мини-игры (тёплая «терракотовая» туманность)
    static let spaceTop = Color(hex: 0x24140D)
    static let spaceBottom = Color(hex: 0x0D0705)
    static let rockLight = Color(hex: 0x9A7B66)
    static let rockDark = Color(hex: 0x5A4334)

    static let cornerRadius: CGFloat = 20
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

// MARK: - Поверхность карточки

struct CardSurface: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
    }
}

extension View {
    func cardSurface(padding: CGFloat = 16) -> some View {
        modifier(CardSurface(padding: padding))
    }
}

// MARK: - Стили кнопок

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(color.opacity(configuration.isPressed ? 0.82 : 1),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var color: Color = Theme.accent
    var fill: Color = Theme.card

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(color.opacity(0.45), lineWidth: 1.5)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
