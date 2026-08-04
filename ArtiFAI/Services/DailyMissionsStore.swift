//
//  DailyMissionsStore.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import Foundation
import Combine

struct DailyMissionReward: Equatable {
    let id: String
    let title: String
    let bonusPoints: Int
}

struct DailyMissionStatus: Identifiable, Equatable {
    let id: String
    let title: String
    let progressText: String
    let isCompleted: Bool
}

@MainActor
final class DailyMissionsStore: ObservableObject {
    @Published private(set) var currentDayKey: String = ""
    @Published private(set) var completedMissionIDs: Set<String> = []

    private var bestStreak: Int = 0
    private var artistCorrect: Int = 0
    private var styleCorrect: Int = 0
    private var periodCorrect: Int = 0
    private var artworksSeen: Int = 0

    private let key = "artifai.daily.missions.v1"

    private struct Snapshot: Codable {
        var dayKey: String
        var completedMissionIDs: [String]
        var bestStreak: Int
        var artistCorrect: Int
        var styleCorrect: Int
        var periodCorrect: Int
        var artworksSeen: Int
    }

    private struct MissionDef {
        enum Metric {
            case streak
            case artist
            case style
            case period
            case seen
        }

        let id: String
        let metric: Metric
        let threshold: Int
        let bonus: Int
    }

    private let defs: [MissionDef] = [
        .init(id: "streak_3", metric: .streak, threshold: 3, bonus: 12),
        .init(id: "streak_5", metric: .streak, threshold: 5, bonus: 20),
        .init(id: "streak_10", metric: .streak, threshold: 10, bonus: 36),

        .init(id: "artist_2", metric: .artist, threshold: 2, bonus: 8),
        .init(id: "artist_5", metric: .artist, threshold: 5, bonus: 15),
        .init(id: "artist_10", metric: .artist, threshold: 10, bonus: 28),

        .init(id: "style_2", metric: .style, threshold: 2, bonus: 8),
        .init(id: "style_5", metric: .style, threshold: 5, bonus: 15),
        .init(id: "style_10", metric: .style, threshold: 10, bonus: 28),

        .init(id: "period_2", metric: .period, threshold: 2, bonus: 8),
        .init(id: "period_5", metric: .period, threshold: 5, bonus: 15),
        .init(id: "period_10", metric: .period, threshold: 10, bonus: 28),

        .init(id: "seen_5", metric: .seen, threshold: 5, bonus: 6),
        .init(id: "seen_10", metric: .seen, threshold: 10, bonus: 12),
        .init(id: "seen_15", metric: .seen, threshold: 15, bonus: 20)
    ]

    init() {
        load()
        rolloverIfNeeded()
    }

    func registerRound(mode: QuizMode, isCorrect: Bool, streakAfterRound: Int, language: SettingsViewModel.Language) -> [DailyMissionReward] {
        rolloverIfNeeded()

        artworksSeen += 1
        bestStreak = max(bestStreak, streakAfterRound)

        if isCorrect {
            switch mode {
            case .artist: artistCorrect += 1
            case .style: styleCorrect += 1
            case .period: periodCorrect += 1
            case .pro: break
            case .timeAttack: break
            }
        }

        let unlocked = evaluateNewCompletions(language: language)
        save()
        return unlocked
    }

    func todayStatuses(language: SettingsViewModel.Language) -> [DailyMissionStatus] {
        rolloverIfNeeded()
        return defs.map { def in
            let threshold = def.threshold
            let value = metricValue(def.metric)
            let done = completedMissionIDs.contains(def.id)
            return DailyMissionStatus(
                id: def.id,
                title: title(for: def, language: language),
                progressText: "\(min(value, threshold))/\(threshold)",
                isCompleted: done
            )
        }
    }

    func completedCount() -> Int {
        completedMissionIDs.count
    }

    func totalCount() -> Int {
        defs.count
    }

    private func evaluateNewCompletions(language: SettingsViewModel.Language) -> [DailyMissionReward] {
        var rewards: [DailyMissionReward] = []
        for def in defs {
            guard !completedMissionIDs.contains(def.id) else { continue }
            if metricValue(def.metric) >= def.threshold {
                completedMissionIDs.insert(def.id)
                rewards.append(
                    DailyMissionReward(
                        id: def.id,
                        title: title(for: def, language: language),
                        bonusPoints: def.bonus
                    )
                )
            }
        }
        return rewards
    }

    private func metricValue(_ metric: MissionDef.Metric) -> Int {
        switch metric {
        case .streak: return bestStreak
        case .artist: return artistCorrect
        case .style: return styleCorrect
        case .period: return periodCorrect
        case .seen: return artworksSeen
        }
    }

    private func title(for def: MissionDef, language: SettingsViewModel.Language) -> String {
        switch (language, def.metric) {
        case (.italian, .streak): return "Streak \(def.threshold)"
        case (.english, .streak): return "Streak \(def.threshold)"
        case (.italian, .artist): return "Artisti \(def.threshold)"
        case (.english, .artist): return "Artists \(def.threshold)"
        case (.italian, .style): return "Stili \(def.threshold)"
        case (.english, .style): return "Styles \(def.threshold)"
        case (.italian, .period): return "Periodi \(def.threshold)"
        case (.english, .period): return "Periods \(def.threshold)"
        case (.italian, .seen): return "Opere viste \(def.threshold)"
        case (.english, .seen): return "Artworks seen \(def.threshold)"
        }
    }

    private func rolloverIfNeeded() {
        let today = dayKey(for: Date())
        guard currentDayKey != today else { return }
        currentDayKey = today
        completedMissionIDs = []
        bestStreak = 0
        artistCorrect = 0
        styleCorrect = 0
        periodCorrect = 0
        artworksSeen = 0
        save()
    }

    private func dayKey(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .gregorian)
        fmt.timeZone = .autoupdatingCurrent
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            currentDayKey = dayKey(for: Date())
            return
        }

        currentDayKey = snap.dayKey
        completedMissionIDs = Set(snap.completedMissionIDs)
        bestStreak = snap.bestStreak
        artistCorrect = snap.artistCorrect
        styleCorrect = snap.styleCorrect
        periodCorrect = snap.periodCorrect
        artworksSeen = snap.artworksSeen
    }

    private func save() {
        let snap = Snapshot(
            dayKey: currentDayKey,
            completedMissionIDs: Array(completedMissionIDs),
            bestStreak: bestStreak,
            artistCorrect: artistCorrect,
            styleCorrect: styleCorrect,
            periodCorrect: periodCorrect,
            artworksSeen: artworksSeen
        )
        guard let data = try? JSONEncoder().encode(snap) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
