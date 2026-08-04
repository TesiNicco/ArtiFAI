//
//  ScoreStore.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import Foundation
import Combine

struct ArtProgressLevel: Identifiable, Equatable {
    let id: Int
    let minScore: Int
    let titleIT: String
    let titleEN: String
}

struct LevelUpEvent: Equatable {
    let fromLevel: ArtProgressLevel
    let toLevel: ArtProgressLevel
    let totalScore: Int
}

@MainActor
final class ScoreStore: ObservableObject {
    @Published private(set) var entries: [ScoreEntry] = []
    @Published private(set) var totalScore: Int = 0

    private let key = "artifai.score.entries.v1"
    private let totalScoreKey = "artifai.score.total.v1"
    private let levels: [ArtProgressLevel] = [
        ArtProgressLevel(id: 1, minScore: 0, titleIT: "Scuola d'arte", titleEN: "Art School Rookie"),
        ArtProgressLevel(id: 2, minScore: 420, titleIT: "Cacciatore di cornici", titleEN: "Frame Hunter"),
        ArtProgressLevel(id: 3, minScore: 960, titleIT: "Detective del pennello", titleEN: "Brush Detective"),
        ArtProgressLevel(id: 4, minScore: 1740, titleIT: "DJ del Rinascimento", titleEN: "Renaissance DJ"),
        ArtProgressLevel(id: 5, minScore: 2700, titleIT: "Liceo artistico", titleEN: "Art High School"),
        ArtProgressLevel(id: 6, minScore: 3900, titleIT: "Archeologo dei musei", titleEN: "Museum Archaeologist"),
        ArtProgressLevel(id: 7, minScore: 5400, titleIT: "Domatore di avanguardie", titleEN: "Avant-Garde Tamer"),
        ArtProgressLevel(id: 8, minScore: 7200, titleIT: "Curatore intergalattico", titleEN: "Intergalactic Curator"),
        ArtProgressLevel(id: 9, minScore: 9450, titleIT: "Critico dell'arte", titleEN: "Art Critic Supreme"),
        ArtProgressLevel(id: 10, minScore: 12150, titleIT: "Premio Pennello d'Oro", titleEN: "Golden Brush Laureate")
    ]

    init() {
        load()
    }

    func add(mode: QuizMode, score: Int, streakBest: Int) {
        guard score > 0 else { return } // evita salvare “partite vuote”
        let e = ScoreEntry(mode: mode, score: score, streakBest: streakBest)
        entries.insert(e, at: 0)
        // tieni uno storico ragionevole
        if entries.count > 300 { entries = Array(entries.prefix(300)) }
        save()
    }

    func last10(for mode: QuizMode) -> [ScoreEntry] {
        entries
            .filter { $0.mode == mode }
            .sorted(by: { $0.date > $1.date })
            .prefix(10)
            .map { $0 }
    }

    func clearAll() {
        entries = []
        totalScore = 0
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: totalScoreKey)
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(entries)
            UserDefaults.standard.set(data, forKey: key)
        } catch {
            // se fallisce, non crashare
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key) else { return }
        do {
            entries = try JSONDecoder().decode([ScoreEntry].self, from: data)
        } catch {
            entries = []
        }

        if let savedTotal = UserDefaults.standard.object(forKey: totalScoreKey) as? Int {
            totalScore = max(0, savedTotal)
        } else {
            // migrazione: primo avvio con nuova feature -> usa somma storico esistente
            totalScore = max(0, entries.map(\.score).reduce(0, +))
            UserDefaults.standard.set(totalScore, forKey: totalScoreKey)
        }
    }
    
    func bestScore(for mode: QuizMode) -> Int {
        entries.filter { $0.mode == mode }.map(\.score).max() ?? 0
    }

    func bestStreak(for mode: QuizMode) -> Int {
        entries.filter { $0.mode == mode }.map(\.streakBest).max() ?? 0
    }

    // MARK: - Cumulative progression

    func addCumulative(points: Int) -> LevelUpEvent? {
        guard points > 0 else { return nil }
        let oldLevel = currentLevel
        totalScore += points
        UserDefaults.standard.set(totalScore, forKey: totalScoreKey)

        let newLevel = currentLevel
        guard newLevel.id > oldLevel.id else { return nil }
        return LevelUpEvent(fromLevel: oldLevel, toLevel: newLevel, totalScore: totalScore)
    }

    var currentLevel: ArtProgressLevel {
        levels.last(where: { totalScore >= $0.minScore }) ?? levels[0]
    }

    func currentLevelTitle(language: SettingsViewModel.Language) -> String {
        language == .italian ? currentLevel.titleIT : currentLevel.titleEN
    }

    func pointsToNextLevel() -> Int {
        guard let next = levels.first(where: { $0.minScore > totalScore }) else { return 0 }
        return max(0, next.minScore - totalScore)
    }

    func progressInCurrentLevel() -> Double {
        let current = currentLevel
        guard let next = levels.first(where: { $0.minScore > totalScore }) else { return 1.0 }
        let span = max(1, next.minScore - current.minScore)
        let inLevel = max(0, totalScore - current.minScore)
        return min(1.0, Double(inLevel) / Double(span))
    }
}
