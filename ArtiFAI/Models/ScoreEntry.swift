//
//  ScoreEntry.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import Foundation

struct ScoreEntry: Identifiable, Codable, Hashable {
    let id: UUID
    let date: Date
    let mode: QuizMode
    let score: Int
    let streakBest: Int

    init(date: Date = Date(), mode: QuizMode, score: Int, streakBest: Int) {
        self.id = UUID()
        self.date = date
        self.mode = mode
        self.score = score
        self.streakBest = streakBest
    }
}
