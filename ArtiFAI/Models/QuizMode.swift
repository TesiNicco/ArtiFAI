//
//  QuizMode.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import Foundation

enum QuizMode: String, Codable, CaseIterable {
    case artist
    case style
    case period
    case pro
    case timeAttack   // ✅ NEW
}

extension QuizMode {
    func title(language: SettingsViewModel.Language) -> String {
        switch (language, self) {
        case (.italian, .artist):     return "Sfida Artista"
        case (.english, .artist):     return "Artist Challenge"

        case (.italian, .style):      return "Sfida Stile"
        case (.english, .style):      return "Style Challenge"

        case (.italian, .period):     return "Sfida Secolo"
        case (.english, .period):     return "Century Challenge"

        case (.italian, .pro):        return "Modalità Pro"
        case (.english, .pro):        return "Pro Mode"

        case (.italian, .timeAttack): return "Sfida a Tempo"
        case (.english, .timeAttack): return "Time Attack"
        }
    }
}
