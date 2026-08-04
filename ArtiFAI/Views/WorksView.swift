//
//  WorksView.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 05/01/26.
//

import SwiftUI
import UIKit

struct WorksView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var collection: CollectionStore

    private let repo: ArtworkRepository = BundleTSVArtworkRepository()
    @State private var artworks: [ArtworkRecord] = []
    @State private var selected: ArtworkRecord? = nil

    // ✅ 3 colonne rigide
    private let cols = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        ScrollView {
            LazyVGrid(columns: cols, spacing: 10) {
                ForEach(artworks, id: \.id) { a in
                    let unlocked = collection.isUnlocked(a.id)

                    WorksCell(artwork: a, unlocked: unlocked)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            guard unlocked else {
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.prepare()
                                impact.impactOccurred()
                                return
                            }
                            selected = a
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(accessibilityTitle(for: a, unlocked: unlocked))
                        .accessibilityHint(unlocked
                                           ? (settings.language == .italian ? "Tocca per aprire i dettagli." : "Tap to open details.")
                                           : (settings.language == .italian ? "Opera bloccata. Indovina correttamente per sbloccarla." : "Locked. Answer correctly to unlock."))
                }
            }
            .padding(16)
        }
        .navigationTitle(settings.language == .italian ? "Opere" : "Works")
        .onAppear {
            if artworks.isEmpty {
                artworks = (try? repo.loadArtworks()) ?? []
            }
        }
        .sheet(item: $selected) { a in
            WorksDetailSheet(artwork: a)
                .environmentObject(settings)
        }
    }

    private func accessibilityTitle(for a: ArtworkRecord, unlocked: Bool) -> String {
        let title = a.displayTitle(language: settings.language)
        if unlocked { return title }
        return settings.language == .italian ? "\(title), bloccata" : "\(title), locked"
    }
}

// MARK: - Cell

private struct WorksCell: View {
    let artwork: ArtworkRecord
    let unlocked: Bool

    // ✅ altezza fissa per evitare overlap
    private let cellHeight: CGFloat = 120

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.ultraThinMaterial)

                // ✅ immagine con size ESPLICITA (niente infinity)
                let innerW = max(0, geo.size.width - 12)
                let innerH = max(0, geo.size.height - 12)

                ZStack {
                    if let ui = ImageLoader.loadBundleImage(relativePath: artwork.file) {
                        Image(uiImage: ui)
                            .resizable()
                            .scaledToFill()
                            .frame(width: innerW, height: innerH)
                            .clipped()
                            .saturation(unlocked ? 1.0 : 0.0)
                            .opacity(unlocked ? 1.0 : 0.35)
                    } else {
                        Image(systemName: "photo")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .position(x: geo.size.width / 2, y: geo.size.height / 2)

                // ✅ lucchetto se bloccata
                if !unlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white.opacity(0.95))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.35))
                        .clipShape(Capsule())
                        .padding(10)
                }
            }
        }
        .frame(height: cellHeight)     // ✅ IMPORTANTISSIMO: vincola il GeometryReader
        .clipped()
    }
}
