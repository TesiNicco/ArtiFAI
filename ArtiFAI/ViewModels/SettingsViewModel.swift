//
//  SettingsViewModel.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import Foundation
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {

    enum Language: String, CaseIterable, Identifiable {
        case italian = "it"
        case english = "en"
        var id: String { rawValue }
    }

    // MARK: - Published settings

    @Published var language: Language {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "language") }
    }

    @Published var autoAdvanceEnabled: Bool {
        didSet { UserDefaults.standard.set(autoAdvanceEnabled, forKey: "autoAdvanceEnabled") }
    }

    /// seconds (e.g. 1.0 – 3.0)
    @Published var autoAdvanceDelay: Double {
        didSet { UserDefaults.standard.set(autoAdvanceDelay, forKey: "autoAdvanceDelay") }
    }

    @Published var weaknessTrainerEnabled: Bool {
        didSet { UserDefaults.standard.set(weaknessTrainerEnabled, forKey: "weaknessTrainerEnabled") }
    }

    // MARK: - Init

    init() {
        let rawLang = UserDefaults.standard.string(forKey: "language")
        self.language = Language(rawValue: rawLang ?? "") ?? .italian

        self.autoAdvanceEnabled =
            UserDefaults.standard.object(forKey: "autoAdvanceEnabled") as? Bool ?? true

        self.autoAdvanceDelay =
            UserDefaults.standard.object(forKey: "autoAdvanceDelay") as? Double ?? 2.0

        self.weaknessTrainerEnabled =
            UserDefaults.standard.object(forKey: "weaknessTrainerEnabled") as? Bool ?? true
    }
}
