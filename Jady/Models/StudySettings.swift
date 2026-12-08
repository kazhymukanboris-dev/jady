import Foundation

enum SettingsKeys {
    static let direction = "studyDirection"
    static let autoSpeak = "autoSpeak"
    static let newCardsPerDay = "newCardsPerDay"
    static let srsTutorialShown = "srsTutorialShown"
    static let didSeedSampleData = "didSeedSampleData"
}

enum StudyDirection: String, CaseIterable, Identifiable {
    case termToDefinition
    case definitionToTerm

    var id: String { rawValue }

    var title: String {
        switch self {
        case .termToDefinition: "Термин → Определение"
        case .definitionToTerm: "Определение → Термин"
        }
    }

    var shortTitle: String {
        switch self {
        case .termToDefinition: "Т → О"
        case .definitionToTerm: "О → Т"
        }
    }

    static var current: StudyDirection {
        let raw = UserDefaults.standard.string(forKey: SettingsKeys.direction) ?? ""
        return StudyDirection(rawValue: raw) ?? .termToDefinition
    }
}

struct LanguageOption: Identifiable, Hashable {
    let code: String
    let name: String
    var id: String { code }

    static let all: [LanguageOption] = [
        LanguageOption(code: "en-US", name: "Английский (США)"),
        LanguageOption(code: "en-GB", name: "Английский (Брит.)"),
        LanguageOption(code: "ru-RU", name: "Русский"),
        LanguageOption(code: "kk-KZ", name: "Казахский"),
        LanguageOption(code: "uk-UA", name: "Украинский"),
        LanguageOption(code: "de-DE", name: "Немецкий"),
        LanguageOption(code: "fr-FR", name: "Французский"),
        LanguageOption(code: "es-ES", name: "Испанский"),
        LanguageOption(code: "it-IT", name: "Итальянский"),
        LanguageOption(code: "pt-BR", name: "Португальский"),
        LanguageOption(code: "tr-TR", name: "Турецкий"),
        LanguageOption(code: "pl-PL", name: "Польский"),
        LanguageOption(code: "zh-CN", name: "Китайский"),
        LanguageOption(code: "ja-JP", name: "Японский"),
        LanguageOption(code: "ko-KR", name: "Корейский"),
        LanguageOption(code: "ar-SA", name: "Арабский")
    ]

    static func name(for code: String) -> String {
        all.first { $0.code == code }?.name ?? code
    }

    static func shortName(for code: String) -> String {
        let name = name(for: code)
        return name.components(separatedBy: " (").first ?? name
    }
}
