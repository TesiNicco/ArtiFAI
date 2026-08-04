//
//  ArtworkDescriptionSheet.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import SwiftUI

struct ArtworkDescriptionSheet: View {
    let artwork: ArtworkRecord
    @EnvironmentObject private var settings: SettingsViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                Text(artwork.displayTitle(language: settings.language))
                    .font(.title2.bold())

                // ✅ titolo secondario (come prima, ma con credits sotto)
                VStack(alignment: .leading, spacing: 4) {

                    Text(artwork.displayPeriod)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    // ✅ NEW: Location
                    if let loc = artwork.displayLocation {
                        Text(loc)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    // ✅ NEW: License (Source)
                    if let licLine = artwork.displayLicenseLine {
                        Text(licLine)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                // ✅ 1) Historical context
                VStack(alignment: .leading, spacing: 8) {
                    Text(sectionTitleHistoricalContext)
                        .font(.headline)

                    Text(historicalContextText)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Divider()

                // ✅ 2) Description
                VStack(alignment: .leading, spacing: 8) {
                    Text(sectionTitleDescription)
                        .font(.headline)

                    Text(descriptionText)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // ✅ 3) Curiosity (solo se c'è)
                if let cur = artwork.curiosityFor(language: settings.language) {
                    Divider()

                    VStack(alignment: .leading, spacing: 8) {
                        Text(sectionTitleCuriosity)
                            .font(.headline)

                        Text(cur)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(20)
        }
        .presentationDetents([.medium, .large])
    }

    private var sectionTitleHistoricalContext: String {
        switch settings.language {
        case .italian: return "Contesto storico"
        case .english: return "Historical context"
        }
    }

    private var sectionTitleDescription: String {
        switch settings.language {
        case .italian: return "Descrizione"
        case .english: return "Description"
        }
    }

    private var sectionTitleCuriosity: String {
        switch settings.language {
        case .italian: return "Curiosità"
        case .english: return "Curiosity"
        }
    }

    private var historicalContextText: String {
        switch settings.language {
        case .italian:
            let t = artwork.historicalContextIT.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "Contesto non disponibile." : t
        case .english:
            let t = artwork.historicalContextEN.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "Context not available." : t
        }
    }

    private var descriptionText: String {
        switch settings.language {
        case .italian:
            let t = artwork.descriptionIT.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "Descrizione non disponibile." : t
        case .english:
            let t = artwork.descriptionEN.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "Description not available." : t
        }
    }
}
