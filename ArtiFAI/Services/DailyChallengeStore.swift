//
//  DailyChallengeStore.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import Foundation
import Combine

@MainActor
final class DailyChallengeStore: ObservableObject {
    @Published private(set) var completedByDay: [String: Int] = [:] // yyyy-MM-dd -> correct count (0...3)
    @Published private(set) var bestConsecutiveDays: Int = 0

    private let key = "artifai.daily.completed.v1"
    private let bestStreakKey = "artifai.daily.beststreak.v1"

    init() {
        load()
    }

    func utcDayKey(for date: Date = Date()) -> String {
        // Backward-compatible name: now aligned to local calendar day.
        localDayKey(for: date)
    }

    private func localDayKey(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .gregorian)
        fmt.timeZone = .autoupdatingCurrent
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }

    private func legacyUTCDayKey(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .gregorian)
        fmt.timeZone = TimeZone(secondsFromGMT: 0)
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }

    var hasCompletedToday: Bool {
        let now = Date()
        let local = localDayKey(for: now)
        let legacy = legacyUTCDayKey(for: now)
        return completedByDay[local] != nil || completedByDay[legacy] != nil
    }

    var todayCorrectCount: Int? {
        let now = Date()
        let local = localDayKey(for: now)
        if let v = completedByDay[local] { return v }
        return completedByDay[legacyUTCDayKey(for: now)]
    }

    func markTodayCompleted(correctCount: Int, date: Date = Date()) {
        let day = localDayKey(for: date)
        completedByDay[day] = max(0, min(3, correctCount))
        let legacy = legacyUTCDayKey(for: date)
        if legacy != day {
            completedByDay.removeValue(forKey: legacy)
        }
        bestConsecutiveDays = max(bestConsecutiveDays, consecutiveDays)
        save()
    }

    var totalCompletedDays: Int {
        completedByDay.count
    }

    var perfectDaysCount: Int {
        completedByDay.values.filter { $0 == 3 }.count
    }

    var consecutiveDays: Int {
        let cal = Calendar(identifier: .gregorian)
        var cursor = cal.startOfDay(for: Date())
        var count = 0

        while true {
            let key = localDayKey(for: cursor)
            guard completedByDay[key] != nil else { break }
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return count
    }

    func clearAllStats() {
        completedByDay = [:]
        bestConsecutiveDays = 0
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: bestStreakKey)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(completedByDay) {
            UserDefaults.standard.set(data, forKey: key)
        }
        UserDefaults.standard.set(bestConsecutiveDays, forKey: bestStreakKey)
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            completedByDay = decoded
        }
        bestConsecutiveDays = UserDefaults.standard.object(forKey: bestStreakKey) as? Int ?? 0

        // Fix legacy UTC day assignment around local midnight (first hours after midnight).
        let cal = Calendar(identifier: .gregorian)
        let hour = cal.component(.hour, from: Date())
        let localToday = localDayKey(for: Date())
        let legacyToday = legacyUTCDayKey(for: Date())
        if hour < 6,
           localToday != legacyToday,
           completedByDay[localToday] == nil,
           let v = completedByDay[legacyToday] {
            completedByDay[localToday] = v
            completedByDay.removeValue(forKey: legacyToday)
            save()
        }
    }
}
