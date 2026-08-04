//
//  WorksDetailSheet.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 05/01/26.
//

import SwiftUI

struct WorksDetailSheet: View {
    let artwork: ArtworkRecord
    @EnvironmentObject private var settings: SettingsViewModel
    @State private var showZoom = false

    var body: some View {
        NavigationStack {
            ScrollView(.vertical) {
                VStack(spacing: 14) {

                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(.ultraThinMaterial)

                        if let ui = ImageLoader.loadBundleImage(relativePath: artwork.file) {
                            Image(uiImage: ui)
                                .resizable()
                                .scaledToFit()
                                .padding(10)
                                .onTapGesture { showZoom = true }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)

                    VStack(alignment: .leading, spacing: 10) {

                        Text(artwork.displayTitle(language: settings.language))
                            .font(.title3.bold())

                        // ✅ riga autore + periodo (come prima)
                        Text("\(artwork.who) • \(artwork.displayPeriod)")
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

                        if !artwork.artisticStyle.isEmpty {
                            Text(artwork.artisticStyleFor(language: settings.language))
                                .font(.headline)
                        }

                        Text(sectionTitleContext)
                            .font(.headline)

                        Text(artwork.historicalContextFor(language: settings.language))
                            .foregroundStyle(.secondary)

                        Text(sectionTitleDescription)
                            .font(.headline)

                        Text(artwork.descriptionFor(language: settings.language))
                            .foregroundStyle(.secondary)

                        // ✅ NEW: Curiosity (solo se presente)
                        if let cur = artwork.curiosityFor(language: settings.language) {
                            Text(sectionTitleCuriosity)
                                .font(.headline)
                                .padding(.top, 6)

                            Text(cur)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 14)
            }
            .navigationTitle(settings.language == .italian ? "Dettagli" : "Details")
            .navigationBarTitleDisplayMode(.inline)
        }
        .fullScreenCover(isPresented: $showZoom) {
            ArtworkZoomView(artwork: artwork)
                .environmentObject(settings)
        }
    }

    private var sectionTitleContext: String {
        settings.language == .italian ? "Contesto storico" : "Historical context"
    }

    private var sectionTitleDescription: String {
        settings.language == .italian ? "Descrizione" : "Description"
    }

    private var sectionTitleCuriosity: String {
        settings.language == .italian ? "Curiosità" : "Curiosity"
    }
}
