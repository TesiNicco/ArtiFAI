//
//  MuseumJourneyView.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import SwiftUI

private struct MuseumStage: Identifiable {
    let id: Int
    let icon: String
    let titleIT: String
    let titleEN: String
    let scoreRequired: Int
    let medalsRequired: Int
}

struct MuseumJourneyView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var scoreStore: ScoreStore
    @EnvironmentObject private var collection: CollectionStore
    @EnvironmentObject private var dailyStore: DailyChallengeStore
    @EnvironmentObject private var discoveryStore: DiscoveryStore

    private let repo: ArtworkRepository = BundleTSVArtworkRepository()
    @State private var artworks: [ArtworkRecord] = []

    private var stages: [MuseumStage] {
        [
            MuseumStage(id: 1, icon: "door.left.hand.open", titleIT: "Atrio dei bozzetti", titleEN: "Sketch Atrium", scoreRequired: 0, medalsRequired: 0),
            MuseumStage(id: 2, icon: "paintpalette.fill", titleIT: "Corridoio del colore", titleEN: "Color Corridor", scoreRequired: 120, medalsRequired: 2),
            MuseumStage(id: 3, icon: "building.columns.fill", titleIT: "Sala dei maestri", titleEN: "Masters Hall", scoreRequired: 300, medalsRequired: 5),
            MuseumStage(id: 4, icon: "sparkles", titleIT: "Galleria delle avanguardie", titleEN: "Avant-Garde Gallery", scoreRequired: 550, medalsRequired: 9),
            MuseumStage(id: 5, icon: "crown.fill", titleIT: "Ala del curatore", titleEN: "Curator Wing", scoreRequired: 900, medalsRequired: 14),
            MuseumStage(id: 6, icon: "trophy.fill", titleIT: "Museo leggendario", titleEN: "Legendary Museum", scoreRequired: 1400, medalsRequired: 20)
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                summaryHeader
                discoveriesHeader
                ForEach(stages) { stage in
                    stageRow(stage)
                }
            }
            .padding(16)
        }
        .navigationTitle(settings.language == .italian ? "Viaggio nel museo" : "Museum Journey")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if artworks.isEmpty {
                artworks = (try? repo.loadArtworks()) ?? []
            }
        }
    }

    private var discoveriesHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(settings.language == .italian ? "Nuove scoperte di oggi" : "Today's new discoveries")
                .font(.system(size: 18, weight: .bold, design: .rounded))

            HStack(spacing: 10) {
                badge(
                    icon: "photo.stack.fill",
                    text: "\(discoveryStore.todayUnlockedArtworkIDs.count)",
                    color: .blue
                )
                badge(
                    icon: "medal.fill",
                    text: "\(discoveryStore.todayUnlockedMedals.count)",
                    color: .yellow
                )
            }

            if !discoveryStore.todayUnlockedMedals.isEmpty {
                ForEach(Array(discoveryStore.todayUnlockedMedals).sorted().prefix(4), id: \.self) { medal in
                    Text("• \(medal)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text(settings.language == .italian ? "Nessuna medaglia sbloccata oggi." : "No medals unlocked today.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var summaryHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(settings.language == .italian ? "Progressi globali" : "Global Progress")
                .font(.system(size: 22, weight: .bold, design: .rounded))

            HStack(spacing: 10) {
                badge(icon: "bolt.fill", text: "\(scoreStore.totalScore)", color: .blue)
                badge(icon: "medal.fill", text: "\(unlockedMedalsCount)", color: .yellow)
                badge(icon: "calendar", text: "\(dailyStore.totalCompletedDays)", color: .green)
            }

            if let next = nextLockedStage {
                Text(
                    settings.language == .italian
                    ? "Prossima sala: \(next.titleIT) • Servono \(max(0, next.scoreRequired - scoreStore.totalScore)) punti e \(max(0, next.medalsRequired - unlockedMedalsCount)) medaglie."
                    : "Next room: \(next.titleEN) • Need \(max(0, next.scoreRequired - scoreStore.totalScore)) points and \(max(0, next.medalsRequired - unlockedMedalsCount)) medals."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            } else {
                Text(settings.language == .italian ? "Museo completo: tutte le sale sbloccate." : "Museum complete: all rooms unlocked.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func stageRow(_ stage: MuseumStage) -> some View {
        let unlocked = isStageUnlocked(stage)
        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(unlocked ? Color.green.opacity(0.22) : Color.gray.opacity(0.2))
                    .frame(width: 44, height: 44)
                Image(systemName: unlocked ? stage.icon : "lock.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(unlocked ? .green : .gray)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(settings.language == .italian ? stage.titleIT : stage.titleEN)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text(
                    settings.language == .italian
                    ? "Richiesti: \(stage.scoreRequired) punti • \(stage.medalsRequired) medaglie"
                    : "Required: \(stage.scoreRequired) points • \(stage.medalsRequired) medals"
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: unlocked ? "checkmark.seal.fill" : "circle")
                .foregroundStyle(unlocked ? .green : .secondary)
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func badge(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(color)
            Text(text).fontWeight(.bold)
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(.thinMaterial)
        .clipShape(Capsule())
    }

    private var nextLockedStage: MuseumStage? {
        stages.first(where: { !isStageUnlocked($0) })
    }

    private func isStageUnlocked(_ stage: MuseumStage) -> Bool {
        scoreStore.totalScore >= stage.scoreRequired && unlockedMedalsCount >= stage.medalsRequired
    }

    private var unlockedMedalsCount: Int {
        artistUnlockedCount + styleUnlockedCount + periodUnlockedCount + generalUnlockedCount
    }

    private var artistUnlockedCount: Int {
        let groups = Dictionary(grouping: artworks) { $0.displayArtist.trimmingCharacters(in: .whitespacesAndNewlines) }
        return groups.values.filter { items in
            let clean = (items.first?.displayArtist ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if clean.isEmpty || clean == "unknown" || clean.contains("unknown") { return false }
            return !items.isEmpty && items.allSatisfy { collection.isUnlocked($0.id) }
        }.count
    }

    private var styleUnlockedCount: Int {
        let groups = Dictionary(grouping: artworks) { styleKey(for: $0) }
        return groups.values.filter { items in
            guard let first = items.first else { return false }
            let key = styleKey(for: first).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if key.isEmpty || key == "unknown" || key.contains("unknown") { return false }
            return items.allSatisfy { collection.isUnlocked($0.id) }
        }.count
    }

    private var periodUnlockedCount: Int {
        let groups = Dictionary(grouping: artworks) { $0.centuryKey ?? "" }
        return groups.filter { !$0.key.isEmpty }
            .values
            .filter { $0.allSatisfy { collection.isUnlocked($0.id) } }
            .count
    }

    private var generalUnlockedCount: Int {
        var c = 0
        if dailyStore.bestConsecutiveDays >= 1 { c += 1 }
        if dailyStore.bestConsecutiveDays >= 2 { c += 1 }
        if dailyStore.bestConsecutiveDays >= 3 { c += 1 }
        if dailyStore.bestConsecutiveDays >= 5 { c += 1 }
        if dailyStore.bestConsecutiveDays >= 7 { c += 1 }
        if dailyStore.bestConsecutiveDays >= 10 { c += 1 }

        if dailyStore.perfectDaysCount >= 1 { c += 1 }
        if dailyStore.perfectDaysCount >= 3 { c += 1 }
        if dailyStore.perfectDaysCount >= 5 { c += 1 }
        if dailyStore.perfectDaysCount >= 10 { c += 1 }

        if dailyStore.totalCompletedDays >= 1 { c += 1 }
        if dailyStore.totalCompletedDays >= 3 { c += 1 }
        if dailyStore.totalCompletedDays >= 7 { c += 1 }
        if dailyStore.totalCompletedDays >= 14 { c += 1 }
        if dailyStore.totalCompletedDays >= 30 { c += 1 }

        if scoreStore.entries.count >= 10 { c += 1 }
        if scoreStore.entries.count >= 25 { c += 1 }
        if scoreStore.entries.count >= 50 { c += 1 }
        if scoreStore.entries.count >= 100 { c += 1 }
        return c
    }

    private func styleKey(for artwork: ArtworkRecord) -> String {
        let en = artwork.labelEN.trimmingCharacters(in: .whitespacesAndNewlines)
        if !en.isEmpty { return en }
        let it = artwork.labelIT.trimmingCharacters(in: .whitespacesAndNewlines)
        if !it.isEmpty { return it }
        return artwork.artisticStyle.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
