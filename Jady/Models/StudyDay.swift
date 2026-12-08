import Foundation
import SwiftData

/// Один день занятий: используется для стрика и счётчика «повторено сегодня».
@Model
final class StudyDay {
    var date: Date = Date()
    var reviews: Int = 0

    init(date: Date, reviews: Int = 0) {
        self.date = date.startOfDay
        self.reviews = reviews
    }
}

enum StudyLog {
    /// Отмечает учебное действие (ответ на карточку, тест, сбитый астероид).
    static func record(in context: ModelContext, count: Int = 1, date: Date = .now) {
        let day = date.startOfDay
        let all = (try? context.fetch(FetchDescriptor<StudyDay>())) ?? []
        if let existing = all.first(where: { $0.date == day }) {
            existing.reviews += count
        } else {
            context.insert(StudyDay(date: day, reviews: count))
        }
    }

    static func streak(days: [StudyDay], today: Date = .now) -> Int {
        let calendar = Calendar.current
        let active = Set(days.filter { $0.reviews > 0 }.map { $0.date.startOfDay })
        var cursor = today.startOfDay

        if !active.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  active.contains(yesterday) else { return 0 }
            cursor = yesterday
        }

        var count = 0
        while active.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    static func reviewedToday(days: [StudyDay], today: Date = .now) -> Int {
        let day = today.startOfDay
        return days.first { $0.date == day }?.reviews ?? 0
    }

    /// Последние 7 дней (от самого старого к сегодняшнему).
    static func weekActivity(days: [StudyDay], today: Date = .now) -> [(date: Date, active: Bool)] {
        let calendar = Calendar.current
        let active = Set(days.filter { $0.reviews > 0 }.map { $0.date.startOfDay })
        return (0..<7).reversed().compactMap { offset -> (date: Date, active: Bool)? in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today.startOfDay) else { return nil }
            return (date, active.contains(date))
        }
    }
}
