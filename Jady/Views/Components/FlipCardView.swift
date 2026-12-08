import SwiftUI

/// Карточка с 3D-переворотом по нажатию.
struct FlipCardView: View {
    let front: String
    let back: String
    let frontLanguage: String
    let backLanguage: String
    var badge: String? = nil
    @Binding var isFlipped: Bool

    var body: some View {
        ZStack {
            CardFace(text: front, language: frontLanguage, badge: badge, hint: "Нажмите, чтобы перевернуть")
                .modifier(FlipModifier(angle: isFlipped ? 180 : 0, isBack: false))
            CardFace(text: back, language: backLanguage, badge: nil, hint: nil)
                .modifier(FlipModifier(angle: isFlipped ? 180 : 0, isBack: true))
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                isFlipped.toggle()
            }
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Перевернуть карточку")
    }
}

/// Анимируемый модификатор: лицевая сторона видна до 90°, обратная — после.
struct FlipModifier: ViewModifier, Animatable {
    var angle: Double
    let isBack: Bool

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        let visible = isBack ? angle >= 90 : angle < 90
        return content
            .rotation3DEffect(.degrees(isBack ? angle - 180 : angle),
                              axis: (x: 0, y: 1, z: 0),
                              perspective: 0.35)
            .opacity(visible ? 1 : 0)
            .allowsHitTesting(visible)
    }
}

struct CardFace: View {
    let text: String
    let language: String
    var badge: String? = nil
    var hint: String? = nil

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .fill(Theme.card)
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)

            Text(text)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.4)
                .padding(.horizontal, 28)
                .padding(.vertical, 64)

            VStack {
                HStack(alignment: .top) {
                    if let badge {
                        BadgeView(text: badge)
                    }
                    Spacer()
                    SpeakButton(text: text, language: language)
                }
                Spacer()
                if let hint {
                    Text(hint)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary.opacity(0.8))
                }
            }
            .padding(16)
        }
        .shadow(color: Theme.textPrimary.opacity(0.07), radius: 14, x: 0, y: 8)
    }
}

/// Контейнер со свайпами влево/вправо и «штампами» подсказок.
struct SwipeableCard<Content: View>: View {
    var leftLabel: String? = nil
    var rightLabel: String? = nil
    var leftColor: Color = Theme.wrong
    var rightColor: Color = Theme.correct
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var offset: CGSize = .zero
    private let threshold: CGFloat = 110

    var body: some View {
        content()
            .overlay(alignment: .topLeading) {
                if let rightLabel {
                    stamp(rightLabel, color: rightColor)
                        .rotationEffect(.degrees(-12))
                        .opacity(Double(max(0, offset.width) / threshold))
                        .padding(.top, 64)
                        .padding(.leading, 20)
                }
            }
            .overlay(alignment: .topTrailing) {
                if let leftLabel {
                    stamp(leftLabel, color: leftColor)
                        .rotationEffect(.degrees(12))
                        .opacity(Double(max(0, -offset.width) / threshold))
                        .padding(.top, 64)
                        .padding(.trailing, 20)
                }
            }
            .offset(x: offset.width, y: offset.height * 0.15)
            .rotationEffect(.degrees(Double(offset.width / 22)), anchor: .bottom)
            .gesture(dragGesture)
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 15)
            .onChanged { value in
                offset = value.translation
            }
            .onEnded { value in
                let width = value.translation.width
                let predicted = value.predictedEndTranslation.width
                if width > threshold || predicted > threshold * 2.2 {
                    flyAway(toRight: true)
                } else if width < -threshold || predicted < -threshold * 2.2 {
                    flyAway(toRight: false)
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        offset = .zero
                    }
                }
            }
    }

    private func flyAway(toRight: Bool) {
        withAnimation(.easeIn(duration: 0.2)) {
            offset = CGSize(width: toRight ? 700 : -700, height: offset.height)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                offset = .zero
                if toRight { onSwipeRight() } else { onSwipeLeft() }
            }
        }
    }

    private func stamp(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.title3.weight(.heavy))
            .foregroundStyle(color)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Theme.card.opacity(0.9), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(color, lineWidth: 3)
            )
    }
}
