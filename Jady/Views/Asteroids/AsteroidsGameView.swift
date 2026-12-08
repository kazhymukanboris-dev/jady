import SwiftUI
import SwiftData

/// Мини-игра «Гравитация / Астероиды».
struct AsteroidsGameView: View {
    let deck: Deck
    private let cards: [Card]

    @State private var game: AsteroidGame
    @State private var input = ""
    @State private var showSettings = false
    @State private var closeAfterSettings = false
    @State private var shakeTrigger: CGFloat = 0
    @State private var inputBorder: Color = .clear
    @FocusState private var inputFocused: Bool

    @AppStorage(SettingsKeys.direction) private var directionRaw = StudyDirection.termToDefinition.rawValue
    @AppStorage(SettingsKeys.autoSpeak) private var autoSpeak = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    init(deck: Deck, cards: [Card]) {
        self.deck = deck
        self.cards = cards
        _game = State(initialValue: AsteroidGame(cards: cards, direction: StudyDirection.current))
    }

    var body: some View {
        ZStack {
            SpaceBackground()
                .ignoresSafeArea()

            VStack(spacing: 12) {
                StudyTopBar(title: "Астероиды",
                            subtitle: deck.title,
                            tint: .white,
                            buttonFill: Color.white.opacity(0.08),
                            buttonStroke: Color.white.opacity(0.15),
                            onClose: { dismiss() },
                            onSettings: { showSettings = true })
                hud
                targetPlate
                playfield
                inputBar
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            if game.isGameOver {
                gameOverOverlay
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: game.isGameOver)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { inputFocused = true }
        }
        .onChange(of: showSettings) { _, isShown in
            game.isPaused = isShown
            if !isShown && !game.isGameOver { inputFocused = true }
        }
        .onChange(of: directionRaw) { _, raw in
            game.direction = StudyDirection(rawValue: raw) ?? .termToDefinition
        }
        .onChange(of: game.isGameOver) { _, isOver in
            if isOver {
                inputFocused = false
                Haptics.error()
            }
        }
        .sheet(isPresented: $showSettings, onDismiss: {
            if closeAfterSettings { dismiss() }
        }) {
            StudySettingsSheet(cards: cards) { closeAfterSettings = true }
        }
        .onDisappear { try? modelContext.save() }
    }

    // MARK: - HUD

    private var hud: some View {
        HStack(spacing: 8) {
            hudItem(icon: "star.fill", title: "Очки", value: "\(game.score)", color: Theme.hard)
            hudItem(icon: "chart.line.uptrend.xyaxis", title: "Уровень", value: "\(game.level)", color: Color(hex: 0x8FC1D4))
            hudItem(icon: "flame.fill", title: "Серия", value: "×\(game.streak)", color: Theme.accent)
                .scaleEffect(game.streak >= 3 ? 1.04 : 1)
            VStack(spacing: 4) {
                Text("Жизни")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
                HStack(spacing: 2) {
                    ForEach(0..<game.maxLives, id: \.self) { index in
                        Image(systemName: index < game.lives ? "heart.fill" : "heart")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Theme.wrong)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .animation(.spring(response: 0.3), value: game.streak)
    }

    private func hudItem(icon: String, title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.3), value: value)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var targetPlate: some View {
        HStack(spacing: 12) {
            Image(systemName: "scope")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(game.target == nil ? "Приготовьтесь…" : "Переведите слово")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                Text(game.target?.prompt ?? "—")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Spacer()
            if let target = game.target {
                SpeakButton(text: target.prompt,
                            language: target.card.frontLanguage(game.direction),
                            size: 14,
                            tint: Theme.hard)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.accent.opacity(0.18), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.accent.opacity(0.5), lineWidth: 1)
        )
    }

    // MARK: - Игровое поле

    private var playfield: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: game.isPaused || game.isGameOver)) { timeline in
            GeometryReader { geometry in
                ZStack {
                    ForEach(game.asteroids) { asteroid in
                        AsteroidView(asteroid: asteroid, isTarget: asteroid.id == game.target?.id)
                            .position(x: asteroid.x * geometry.size.width,
                                      y: CGFloat(asteroid.progress) * geometry.size.height)
                    }

                    VStack {
                        Spacer()
                        LinearGradient(colors: [Theme.wrong.opacity(0), Theme.wrong.opacity(0.35)],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(height: 26)
                    }

                    if let feedback = game.feedback {
                        VStack {
                            Spacer()
                            Text(feedback.text)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background((feedback.isHit ? Theme.correct : Theme.wrong).opacity(0.85), in: Capsule())
                                .padding(.bottom, 36)
                        }
                        .id(feedback.id)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: game.feedback)
            }
            .onChange(of: timeline.date) { _, date in
                game.tick(now: date)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
        .frame(maxHeight: .infinity)
    }

    // MARK: - Ввод

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("Перевод",
                      text: $input,
                      prompt: Text("Введите перевод…").foregroundColor(.white.opacity(0.4)))
                .focused($inputFocused)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .tint(Theme.hard)
                .onSubmit(submit)
                .onChange(of: input) { _, value in autoCheck(value) }

            Button(action: submit) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(Theme.accent)
            }
            .accessibilityLabel("Отправить")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(inputBorder, lineWidth: 2)
        )
        .modifier(ShakeEffect(animatableData: shakeTrigger))
    }

    private func submit() {
        switch game.submit(input, penalizeMiss: true) {
        case .hit(let asteroid):
            handleHit(asteroid)
        case .miss:
            Haptics.error()
            flashInput(Theme.wrong)
            withAnimation(.linear(duration: 0.4)) { shakeTrigger += 1 }
        case .empty:
            break
        }
        inputFocused = true
    }

    /// Проверка «на лету»: правильный ответ засчитывается без нажатия Enter.
    private func autoCheck(_ value: String) {
        guard !value.isEmpty else { return }
        if case .hit(let asteroid) = game.submit(value, penalizeMiss: false) {
            handleHit(asteroid)
        }
    }

    private func handleHit(_ asteroid: Asteroid) {
        input = ""
        Haptics.success()
        flashInput(Theme.correct)
        StudyLog.record(in: modelContext)
        if autoSpeak {
            SpeechService.shared.speak(asteroid.prompt, language: asteroid.card.frontLanguage(game.direction))
        }
    }

    private func flashInput(_ color: Color) {
        withAnimation(.easeOut(duration: 0.1)) { inputBorder = color }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            withAnimation(.easeOut(duration: 0.3)) { inputBorder = .clear }
        }
    }

    // MARK: - Конец игры

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "sparkles")
                    .font(.system(size: 46, weight: .bold))
                    .foregroundStyle(Theme.hard)
                Text("Игра окончена")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    resultTile(title: "Очки", value: "\(game.score)", color: Theme.hard)
                    resultTile(title: "Уровень", value: "\(game.level)", color: Color(hex: 0x8FC1D4))
                    resultTile(title: "Лучшая серия", value: "×\(game.bestStreak)", color: Theme.accent)
                    resultTile(title: "Сбито", value: "\(game.destroyed)", color: Theme.correct)
                }

                Button("Играть снова") {
                    game.restart()
                    input = ""
                    inputFocused = true
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Выйти") { dismiss() }
                    .buttonStyle(SecondaryButtonStyle(color: .white, fill: Color.white.opacity(0.06)))
            }
            .padding(24)
            .background(Theme.spaceTop, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )
            .padding(24)
        }
    }

    private func resultTile(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Астероид

struct AsteroidView: View {
    let asteroid: Asteroid
    let isTarget: Bool

    var body: some View {
        ZStack {
            ZStack {
                RockShape(seed: asteroid.shapeSeed)
                    .fill(LinearGradient(colors: [Theme.rockLight, Theme.rockDark],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        RockShape(seed: asteroid.shapeSeed)
                            .stroke(Color(hex: 0xC9A890).opacity(0.55), lineWidth: 1.5)
                    )
                    .overlay(craters)
                    .frame(width: asteroid.size, height: asteroid.size)
                    .rotationEffect(.degrees(asteroid.progress * asteroid.spin * 4))

                if isTarget {
                    Circle()
                        .strokeBorder(Theme.accent, style: StrokeStyle(lineWidth: 2, dash: [6, 6]))
                        .frame(width: asteroid.size + 20, height: asteroid.size + 20)
                }

                Text(asteroid.prompt)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.5), in: Capsule())
                    .frame(maxWidth: asteroid.size + 50)
            }
            .scaleEffect(asteroid.isExploding ? 1.5 : 1)
            .opacity(asteroid.isExploding ? 0 : 1)
            .animation(.easeOut(duration: 0.35), value: asteroid.isExploding)

            if asteroid.isExploding {
                ExplosionView()
            }
        }
    }

    private var craters: some View {
        GeometryReader { geometry in
            let side = geometry.size.width
            ZStack {
                Circle().fill(Color.black.opacity(0.18))
                    .frame(width: side * 0.22, height: side * 0.22)
                    .position(x: side * 0.32, y: side * 0.34)
                Circle().fill(Color.black.opacity(0.14))
                    .frame(width: side * 0.14, height: side * 0.14)
                    .position(x: side * 0.68, y: side * 0.62)
                Circle().fill(Color.black.opacity(0.12))
                    .frame(width: side * 0.1, height: side * 0.1)
                    .position(x: side * 0.42, y: side * 0.74)
            }
        }
    }
}

struct ExplosionView: View {
    @State private var expanded = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.hard.opacity(0.7))
                .frame(width: 44, height: 44)
                .scaleEffect(expanded ? 3.4 : 0.3)
                .opacity(expanded ? 0 : 1)
            ForEach(0..<12, id: \.self) { index in
                let angle = Double(index) / 12 * 2 * Double.pi
                Circle()
                    .fill(index.isMultiple(of: 2) ? Theme.hard : Theme.accent)
                    .frame(width: 9, height: 9)
                    .offset(x: expanded ? CGFloat(cos(angle) * 80) : 0,
                            y: expanded ? CGFloat(sin(angle) * 80) : 0)
                    .opacity(expanded ? 0 : 1)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) { expanded = true }
        }
    }
}

/// Неровный многоугольник «камня», форма стабильна благодаря seed.
struct RockShape: Shape {
    let seed: UInt64

    func path(in rect: CGRect) -> Path {
        var generator = SeededGenerator(seed: seed)
        let pointCount = 11
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2

        var points: [CGPoint] = []
        for index in 0..<pointCount {
            let angle = Double(index) / Double(pointCount) * 2 * Double.pi
            let r = radius * CGFloat(Double.random(in: 0.78...1.0, using: &generator))
            points.append(CGPoint(x: center.x + CGFloat(cos(angle)) * r,
                                  y: center.y + CGFloat(sin(angle)) * r))
        }

        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }
}

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 9 * sin(animatableData * .pi * 4), y: 0))
    }
}

// MARK: - Космический фон

struct SpaceBackground: View {
    private struct Star {
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let opacity: Double
    }

    @State private var stars: [Star] = (0..<140).map { _ in
        Star(x: CGFloat.random(in: 0...1),
             y: CGFloat.random(in: 0...1),
             size: CGFloat.random(in: 0.8...2.6),
             opacity: Double.random(in: 0.25...1))
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.spaceTop, Theme.spaceBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Theme.accent.opacity(0.28), .clear],
                           center: .topTrailing, startRadius: 10, endRadius: 420)
            RadialGradient(colors: [Theme.good.opacity(0.14), .clear],
                           center: .bottomLeading, startRadius: 10, endRadius: 380)
            Canvas { context, size in
                for star in stars {
                    let rect = CGRect(x: star.x * size.width,
                                      y: star.y * size.height,
                                      width: star.size,
                                      height: star.size)
                    context.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(star.opacity)))
                }
            }
        }
    }
}
