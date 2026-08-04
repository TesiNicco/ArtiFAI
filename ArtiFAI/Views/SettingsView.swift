//
//  SettingsView.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsViewModel

    var body: some View {
        Form {
            Section(L10n.settingsSectionLanguage(settings.language)) {
                Picker(L10n.settingsSectionLanguage(settings.language), selection: $settings.language) {
                    Text("Italiano").tag(SettingsViewModel.Language.italian)
                    Text("English").tag(SettingsViewModel.Language.english)
                }
                .pickerStyle(.segmented)
            }

            Section(L10n.settingsSectionGame(settings.language)) {
                Toggle(
                    settings.language == .italian ? "Weakness Trainer" : "Weakness Trainer",
                    isOn: $settings.weaknessTrainerEnabled
                )

                Toggle(L10n.settingsAutoAdvance(settings.language), isOn: $settings.autoAdvanceEnabled)

                if settings.autoAdvanceEnabled {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.settingsAutoAdvanceDelayTitle(settings.language))

                        Slider(
                            value: $settings.autoAdvanceDelay,
                            in: 0.8...3.0,
                            step: 0.2
                        )

                        Text(L10n.secondsLabel(settings.language, settings.autoAdvanceDelay))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(L10n.settingsTitle(settings.language))
    }
}
