//
//  L10n.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import Foundation

enum L10n {

    // MARK: - App

    static func appTitle(_ lang: SettingsViewModel.Language) -> String {
        "ArtiFAI"
    }

    static func appSubtitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian:
            return "Un quiz d’arte semplice e veloce."
        case .english:
            return "A simple, fast art quiz."
        }
    }

    // MARK: - Menu

    // MARK: - Game

    static func gameTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Gioca"
        case .english: return "Play"
        }
    }

    static func loading(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Caricamento..."
        case .english: return "Loading..."
        }
    }

    static func errorTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Ops, qualcosa non va"
        case .english: return "Something went wrong"
        }
    }

    static func retry(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Riprova"
        case .english: return "Retry"
        }
    }

    static func quizPromptArtist(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Chi è l’artista?"
        case .english: return "Who is the artist?"
        }
    }

    static func quizPromptProArtist(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Dettaglio Pro: chi è l’artista?"
        case .english: return "Pro detail: who is the artist?"
        }
    }

    static func quizPromptProStyle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Dettaglio Pro: qual è lo stile?"
        case .english: return "Pro detail: what is the style?"
        }
    }

    static func quizPromptProTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Dettaglio Pro: qual è il titolo dell’opera?"
        case .english: return "Pro detail: what is the artwork title?"
        }
    }

    static func buttonNext(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Nuova opera"
        case .english: return "New artwork"
        }
    }

    // MARK: - Misc

    static func imageNotFound(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Immagine non trovata"
        case .english: return "Image not found"
        }
    }
    
    // MARK: - Settings

    static func settingsTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Impostazioni"
        case .english: return "Settings"
        }
    }

    static func settingsSectionLanguage(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Lingua"
        case .english: return "Language"
        }
    }

    static func settingsSectionGame(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Gioco"
        case .english: return "Game"
        }
    }

    static func settingsAutoAdvance(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Avanza automaticamente"
        case .english: return "Auto-advance"
        }
    }

    static func settingsAutoAdvanceDelayTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Tempo prima della prossima opera"
        case .english: return "Time before next artwork"
        }
    }

    static func secondsLabel(_ lang: SettingsViewModel.Language, _ value: Double) -> String {
        switch lang {
        case .italian: return String(format: "%.1f secondi", value)
        case .english: return String(format: "%.1f seconds", value)
        }
    }
    
    static func infoButton(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Info"
        case .english: return "Info"
        }
    }

    static func curiosityPopupTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Lo sapevi che..."
        case .english: return "Time for a curiosity"
        }
    }

    static func curiosityPopupSkip(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Salta"
        case .english: return "Skip"
        }
    }

    // Menu cards
    static func menuCardArtistTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Sfida Artista"
        case .english: return "Artist Challenge"
        }
    }
    
    static func menuCardArtistSubtitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Indovina l’artista"
        case .english: return "Guess the artist"
        }
    }

    static func menuCardPeriodTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Sfida Periodo"
        case .english: return "Period Challenge"
        }
    }
    
    static func menuCardPeriodSubtitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Indovina l’epoca"
        case .english: return "Guess the period"
        }
    }

    static func menuCardSettingsTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Impostazioni"
        case .english: return "Settings"
        }
    }
    
    static func menuCardSettingsSubtitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Lingua, auto-avanzamento e preferenze."
        case .english: return "Language, auto-advance, and preferences."
        }
    }
    
    static func quizPromptCentury(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "A quale secolo appartiene l’opera?"
        case .english: return "Which century does this artwork belong to?"
        }
    }
    
    static func quizPromptStyle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Qual è lo stile?"
        case .english: return "What is the style?"
        }
    }

    // Menu card
    static func menuCardStyleTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Sfida Stile"
        case .english: return "Style Challenge"
        }
    }
    static func menuCardStyleSubtitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Indovina lo stile"
        case .english: return "Guess the style"
        }
    }

    static func menuCardProTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Modalità Pro"
        case .english: return "Pro Mode"
        }
    }

    static func menuCardProSubtitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Dettagli ritagliati: artista, stile o titolo"
        case .english: return "Cropped details: artist, style, or title"
        }
    }

    static func menuCardMedalsTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Medaglie"
        case .english: return "Medals"
        }
    }

    static func menuCardMedalsSubtitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Sblocca tutti gli artisti e gli stili."
        case .english: return "Unlock all artist and style medals."
        }
    }

    static func medalsTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Medaglie"
        case .english: return "Medals"
        }
    }

    static func medalsHeaderTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "La tua collezione"
        case .english: return "Your collection"
        }
    }

    static func medalsHeaderSubtitle(_ lang: SettingsViewModel.Language, unlocked: Int, total: Int) -> String {
        switch lang {
        case .italian: return "Sbloccate: \(unlocked)/\(total)"
        case .english: return "Unlocked: \(unlocked)/\(total)"
        }
    }

    static func medalsArtistsTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Medaglie Artista"
        case .english: return "Artist Medals"
        }
    }

    static func medalsStylesTitle(_ lang: SettingsViewModel.Language) -> String {
        switch lang {
        case .italian: return "Medaglie Stile"
        case .english: return "Style Medals"
        }
    }
}
