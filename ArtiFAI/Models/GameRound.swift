//
//  GameRound.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import Foundation

struct GameRound: Equatable {
    let artwork: ArtworkRecord
    let prompt: String
    let choices: [String]
    let correctAnswer: String
    let mode: QuizMode
}
