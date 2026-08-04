//
//  MedalsView.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import SwiftUI
import UIKit

struct MedalsView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var collection: CollectionStore
    @EnvironmentObject private var scoreStore: ScoreStore
    @EnvironmentObject private var dailyStore: DailyChallengeStore

    private let repo: ArtworkRepository = BundleTSVArtworkRepository()
    @State private var artworks: [ArtworkRecord] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                categoryLink(
                    title: L10n.medalsArtistsTitle(settings.language),
                    subtitle: settings.language == .italian ? "Collezione per artista" : "Collection by artist",
                    color: .blue,
                    medals: artistMedals
                )
                categoryLink(
                    title: L10n.medalsStylesTitle(settings.language),
                    subtitle: settings.language == .italian ? "Collezione per stile" : "Collection by style",
                    color: .green,
                    medals: styleMedals
                )
                categoryLink(
                    title: settings.language == .italian ? "Medaglie Secolo" : "Period Medals",
                    subtitle: settings.language == .italian ? "Collezione per secolo" : "Collection by period",
                    color: .purple,
                    medals: periodMedals
                )
                categoryLink(
                    title: settings.language == .italian ? "Medaglie Generali" : "General Medals",
                    subtitle: settings.language == .italian ? "Progressi globali e giornalieri" : "Global and daily progress",
                    color: .orange,
                    medals: generalMedals
                )
            }
            .padding(16)
        }
        .navigationTitle(L10n.medalsTitle(settings.language))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if artworks.isEmpty {
                artworks = (try? repo.loadArtworks()) ?? []
            }
        }
    }

    private var header: some View {
        let allMedals = artistMedals + styleMedals + periodMedals + generalMedals
        let all = allMedals.count
        let unlocked = allMedals.filter(\.isUnlocked).count

        return VStack(alignment: .leading, spacing: 6) {
            Text(L10n.medalsHeaderTitle(settings.language))
                .font(.system(size: 22, weight: .bold, design: .rounded))

            Text(L10n.medalsHeaderSubtitle(settings.language, unlocked: unlocked, total: all))
                .foregroundStyle(.secondary)

            difficultyLegend
                .padding(.top, 6)
        }
    }

    private var difficultyLegend: some View {
        HStack(spacing: 12) {
            legendPill(color: Color.green, text: settings.language == .italian ? "Facile (<=2)" : "Easy (<=2)")
            legendPill(color: Color.blue, text: settings.language == .italian ? "Media (<=5)" : "Medium (<=5)")
            legendPill(color: Color.red, text: settings.language == .italian ? "Difficile (>5)" : "Hard (>5)")
        }
    }

    private func legendPill(color: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 9, height: 9)
            Text(text)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }

    private func categoryLink(title: String, subtitle: String, color: Color, medals: [MedalItem]) -> some View {
        NavigationLink {
            MedalCategoryDetailView(title: title, medals: medals)
                .environmentObject(settings)
                .environmentObject(collection)
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(color.opacity(0.9))
                    .frame(width: 12, height: 12)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(medals.filter(\.isUnlocked).count)/\(medals.count)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var artistMedals: [MedalItem] {
        let groups = Dictionary(grouping: artworks) { $0.displayArtist.trimmingCharacters(in: .whitespacesAndNewlines) }

        return groups
            .compactMap { name, items -> MedalItem? in
                guard isUsableKey(name) else { return nil }
                let cleanName = cleanDisplayName(name)
                guard !cleanName.isEmpty, !items.isEmpty else { return nil }
                let sortedItems = items.sorted {
                    $0.displayTitle(language: settings.language).localizedCaseInsensitiveCompare($1.displayTitle(language: settings.language)) == .orderedAscending
                }
                let canonical = normalizeKey(cleanName)

                return MedalItem(
                    id: "artist:\(canonical):\(sortedItems.map(\.id).joined(separator: "|"))",
                    name: cleanName,
                    kind: .artist,
                    artworks: sortedItems,
                    unlockedCount: items.filter { collection.isUnlocked($0.id) }.count,
                    totalOverride: nil
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var styleMedals: [MedalItem] {
        let groups = Dictionary(grouping: artworks) { styleKey(for: $0) }

        return groups
            .compactMap { key, items -> MedalItem? in
                guard isUsableKey(key), !items.isEmpty else { return nil }

                let localizedName = items.first?.displayStyle(language: settings.language).trimmingCharacters(in: .whitespacesAndNewlines)
                let name = cleanDisplayName((localizedName?.isEmpty == false) ? localizedName! : key)
                guard !name.isEmpty else { return nil }
                let sortedItems = items.sorted {
                    $0.displayTitle(language: settings.language).localizedCaseInsensitiveCompare($1.displayTitle(language: settings.language)) == .orderedAscending
                }
                let canonical = normalizeKey(key)

                return MedalItem(
                    id: "style:\(canonical):\(sortedItems.map(\.id).joined(separator: "|"))",
                    name: name,
                    kind: .style,
                    artworks: sortedItems,
                    unlockedCount: items.filter { collection.isUnlocked($0.id) }.count,
                    totalOverride: nil
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var periodMedals: [MedalItem] {
        let groups = Dictionary(grouping: artworks) { $0.centuryKey ?? "" }

        return groups
            .compactMap { key, items -> MedalItem? in
                guard !key.isEmpty, !items.isEmpty else { return nil }
                let name = items.first?.centuryLabel(language: settings.language) ?? key
                let sortedItems = items.sorted {
                    $0.displayTitle(language: settings.language).localizedCaseInsensitiveCompare($1.displayTitle(language: settings.language)) == .orderedAscending
                }

                return MedalItem(
                    id: "period:\(normalizeKey(key)):\(sortedItems.map(\.id).joined(separator: "|"))",
                    name: name,
                    kind: .period,
                    artworks: sortedItems,
                    unlockedCount: items.filter { collection.isUnlocked($0.id) }.count,
                    totalOverride: nil
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var generalMedals: [MedalItem] {
        var out: [MedalItem] = []

        let streakThresholds = [1, 2, 3, 5, 7, 10]
        for t in streakThresholds {
            out.append(
                MedalItem(
                    id: "general:streak:\(t)",
                    name: settings.language == .italian ? "Streak giornaliera x\(t)" : "Daily streak x\(t)",
                    kind: .general,
                    artworks: [],
                    unlockedCount: dailyStore.bestConsecutiveDays >= t ? 1 : 0,
                    totalOverride: 1
                )
            )
        }

        let perfectThresholds = [1, 3, 5, 10]
        for t in perfectThresholds {
            out.append(
                MedalItem(
                    id: "general:perfect:\(t)",
                    name: settings.language == .italian ? "3/3 perfette x\(t)" : "Perfect 3/3 x\(t)",
                    kind: .general,
                    artworks: [],
                    unlockedCount: dailyStore.perfectDaysCount >= t ? 1 : 0,
                    totalOverride: 1
                )
            )
        }

        let completedThresholds = [1, 3, 7, 14, 30]
        for t in completedThresholds {
            out.append(
                MedalItem(
                    id: "general:completed:\(t)",
                    name: settings.language == .italian ? "Sfide giornaliere x\(t)" : "Daily challenges x\(t)",
                    kind: .general,
                    artworks: [],
                    unlockedCount: dailyStore.totalCompletedDays >= t ? 1 : 0,
                    totalOverride: 1
                )
            )
        }

        let playedThresholds = [10, 25, 50, 100]
        for t in playedThresholds {
            out.append(
                MedalItem(
                    id: "general:played:\(t)",
                    name: settings.language == .italian ? "Partite giocate x\(t)" : "Games played x\(t)",
                    kind: .general,
                    artworks: [],
                    unlockedCount: scoreStore.entries.count >= t ? 1 : 0,
                    totalOverride: 1
                )
            )
        }

        return out
    }

    private func styleKey(for artwork: ArtworkRecord) -> String {
        let en = artwork.labelEN.trimmingCharacters(in: .whitespacesAndNewlines)
        if !en.isEmpty { return en }

        let it = artwork.labelIT.trimmingCharacters(in: .whitespacesAndNewlines)
        if !it.isEmpty { return it }

        return artwork.artisticStyle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func isUsableKey(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if t.isEmpty { return false }
        if t == "unknown" || t == "n/a" { return false }
        return !t.contains("unknown")
    }

    private func cleanDisplayName(_ s: String) -> String {
        s.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\t", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func normalizeKey(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCanonicalMapping
            .lowercased()
    }
}

private struct MedalItem: Identifiable, Hashable {
    enum Kind: Hashable {
        case artist
        case style
        case period
        case general
    }

    let id: String
    let name: String
    let kind: Kind
    let artworks: [ArtworkRecord]
    let unlockedCount: Int
    let totalOverride: Int?

    enum Difficulty {
        case easy
        case medium
        case hard
    }

    var total: Int { totalOverride ?? artworks.count }
    var isUnlocked: Bool { total > 0 && unlockedCount == total }
    var difficulty: Difficulty {
        if total <= 2 { return .easy }
        if total <= 5 { return .medium }
        return .hard
    }
}

private struct MedalCategoryDetailView: View {
    let title: String
    let medals: [MedalItem]
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var collection: CollectionStore
    @State private var selectedMedal: MedalItem?

    private let cols = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if medals.isEmpty {
                    Text(settings.language == .italian ? "Nessuna medaglia disponibile." : "No medals available.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    LazyVGrid(columns: cols, spacing: 14) {
                        ForEach(medals) { medal in
                            Button {
                                if medal.kind != .general && !medal.artworks.isEmpty {
                                    selectedMedal = medal
                                }
                            } label: {
                                MedalCard(medal: medal, language: settings.language)
                            }
                            .buttonStyle(PressableCardStyle())
                        }
                    }
                }
            }
            .padding(16)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedMedal) { medal in
            MedalGallerySheet(medal: medal)
                .environmentObject(settings)
                .environmentObject(collection)
        }
    }
}

private struct MedalCard: View {
    let medal: MedalItem
    let language: SettingsViewModel.Language
    @State private var spin = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(cardGradient)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.25), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    MedalCoin(isUnlocked: medal.isUnlocked)
                        .rotationEffect(.degrees(spin ? 360 : 0))
                        .animation(
                            medal.isUnlocked ? .linear(duration: 7.0).repeatForever(autoreverses: false) : .none,
                            value: spin
                        )

                    Spacer()

                    Text(kindTitle)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(.black.opacity(0.22))
                        .clipShape(Capsule())
                }

                Text(medal.name)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .lineLimit(2)
                    .foregroundStyle(.white)

                Text("\(medal.unlockedCount)/\(medal.total)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.92))
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 136, alignment: .leading)

            if !medal.isUnlocked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.35))
                    .clipShape(Capsule())
                    .padding(10)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onAppear { spin = true }
    }

    private var cardGradient: LinearGradient {
        if medal.isUnlocked { return unlockedGradient }
        return LinearGradient(
            colors: [Color.gray.opacity(0.72), Color.black.opacity(0.58)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var unlockedGradient: LinearGradient {
        let primary: Color
        switch medal.difficulty {
        case .easy: primary = .green
        case .medium: primary = .blue
        case .hard: primary = .red
        }
        return LinearGradient(
            colors: [primary, primary.opacity(0.78), Color.white.opacity(0.22)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var kindTitle: String {
        switch (language, medal.kind) {
        case (.italian, .artist): return "Artista"
        case (.english, .artist): return "Artist"
        case (.italian, .style): return "Stile"
        case (.english, .style): return "Style"
        case (.italian, .period): return "Secolo"
        case (.english, .period): return "Period"
        case (.italian, .general): return "Generale"
        case (.english, .general): return "General"
        }
    }
}

private struct MedalCoin: View {
    let isUnlocked: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: isUnlocked
                            ? [Color.yellow.opacity(0.98), Color.orange.opacity(0.95), Color.red.opacity(0.8)]
                            : [Color.gray.opacity(0.78), Color.black.opacity(0.58)],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 28
                    )
                )
                .frame(width: 44, height: 44)
            Circle()
                .stroke(Color.white.opacity(0.42), lineWidth: 2)
                .frame(width: 44, height: 44)
            Image(systemName: "medal.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white.opacity(isUnlocked ? 0.96 : 0.7))
        }
    }
}

private struct MedalGallerySheet: View {
    let medal: MedalItem
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var collection: CollectionStore

    @State private var page: Int = 0
    @State private var selectedArtwork: ArtworkRecord?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text(medal.name)
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)

                Text("\(medal.unlockedCount)/\(medal.total)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                TabView(selection: $page) {
                    ForEach(Array(medal.artworks.enumerated()), id: \.element.id) { idx, artwork in
                        MedalArtworkSlide(
                            artwork: artwork,
                            isUnlocked: collection.isUnlocked(artwork.id),
                            language: settings.language
                        ) {
                            selectedArtwork = artwork
                        }
                        .tag(idx)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 560)
                .frame(maxWidth: .infinity, alignment: .center)

                HStack(spacing: 7) {
                    ForEach(0..<medal.artworks.count, id: \.self) { idx in
                        Circle()
                            .fill(idx == page ? Color.primary : Color.secondary.opacity(0.35))
                            .frame(width: idx == page ? 8 : 6, height: idx == page ? 8 : 6)
                    }
                }

                Spacer(minLength: 6)
            }
            .padding(.top, 10)
            .navigationTitle(settings.language == .italian ? "Medaglia" : "Medal")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(item: $selectedArtwork) { artwork in
            WorksDetailSheet(artwork: artwork)
                .environmentObject(settings)
        }
    }
}

private struct MedalArtworkSlide: View {
    let artwork: ArtworkRecord
    let isUnlocked: Bool
    let language: SettingsViewModel.Language
    let onTapUnlocked: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThinMaterial)

                if let ui = ImageLoader.loadBundleImage(relativePath: artwork.file) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                        .padding(12)
                        .saturation(isUnlocked ? 1.0 : 0.0)
                        .opacity(isUnlocked ? 1.0 : 0.35)
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(.secondary)
                }

                if !isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white.opacity(0.96))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.35))
                        .clipShape(Capsule())
                        .padding(10)
                }
            }
            .frame(height: 320)
            .onTapGesture {
                if isUnlocked {
                    onTapUnlocked()
                } else {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.prepare()
                    impact.impactOccurred()
                }
            }

            Text(artwork.displayTitle(language: language))
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .lineLimit(3)
                .multilineTextAlignment(.center)

            Text(artwork.displayArtist)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 6) {
                Text(artwork.displayPeriod)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)

                let style = artwork.displayStyle(language: language).trimmingCharacters(in: .whitespacesAndNewlines)
                if !style.isEmpty {
                    Text(style)
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                if let loc = artwork.displayLocation {
                    Text(loc)
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if let lic = artwork.displayLicenseLine {
                    Text(lic)
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
    }
}
