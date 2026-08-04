//
//  ScoreView.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import SwiftUI
import Charts

struct ScoreView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var scoreStore: ScoreStore
    @EnvironmentObject private var collection: CollectionStore
    @EnvironmentObject private var dailyStore: DailyChallengeStore
    @EnvironmentObject private var dailyMissionsStore: DailyMissionsStore
    @EnvironmentObject private var discoveryStore: DiscoveryStore
    @State private var showClearOptions = false
    @State private var showFinalConfirm = false
    @State private var clearAlsoArtworks = false
    @State private var clearAlsoMedals = false

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {

                header
                globalProgressCard
                dailyMissionsCard
                museumJourneyCard

                ModeScoreSection(
                    title: modeTitle(.artist),
                    color: Color.blue,
                    items: scoreStore.last10(for: .artist),
                    bestScore: scoreStore.bestScore(for: .artist),
                    bestStreak: scoreStore.bestStreak(for: .artist),
                    language: settings.language
                )

                ModeScoreSection(
                    title: modeTitle(.style),
                    color: Color.green,
                    items: scoreStore.last10(for: .style),
                    bestScore: scoreStore.bestScore(for: .style),
                    bestStreak: scoreStore.bestStreak(for: .style),
                    language: settings.language
                )

                ModeScoreSection(
                    title: modeTitle(.period),
                    color: Color.purple,
                    items: scoreStore.last10(for: .period),
                    bestScore: scoreStore.bestScore(for: .period),
                    bestStreak: scoreStore.bestStreak(for: .period),
                    language: settings.language
                )

                ModeScoreSection(
                    title: modeTitle(.pro),
                    color: Color.indigo,
                    items: scoreStore.last10(for: .pro),
                    bestScore: scoreStore.bestScore(for: .pro),
                    bestStreak: scoreStore.bestStreak(for: .pro),
                    language: settings.language
                )

                // ✅ Time Attack (se lo stai registrando nello ScoreStore)
                ModeScoreSection(
                    title: modeTitle(.timeAttack),
                    color: Color.orange,
                    items: scoreStore.last10(for: .timeAttack),
                    bestScore: scoreStore.bestScore(for: .timeAttack),
                    bestStreak: scoreStore.bestStreak(for: .timeAttack),
                    language: settings.language
                )

                Button(role: .destructive) {
                    showClearOptions = true
                } label: {
                    Text(settings.language == .italian ? "Azzera punteggi" : "Clear scores")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                .padding(.top, 6)
            }
            .padding(20)
        }
        .navigationTitle(settings.language == .italian ? "Punteggi" : "Scores")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            settings.language == .italian ? "Cosa vuoi cancellare?" : "What do you want to clear?",
            isPresented: $showClearOptions,
            titleVisibility: .visible
        ) {
            Button(settings.language == .italian
                   ? "Solo punteggi (mantieni opere sbloccate)"
                   : "Scores only (keep unlocked artworks)") {
                clearAlsoArtworks = false
                clearAlsoMedals = false
                showFinalConfirm = true
            }

            Button(settings.language == .italian
                   ? "Punteggi + opere sbloccate"
                   : "Scores + unlocked artworks", role: .destructive) {
                clearAlsoArtworks = true
                clearAlsoMedals = false
                showFinalConfirm = true
            }

            Button(settings.language == .italian
                   ? "Punteggi + tutte le medaglie"
                   : "Scores + all medals", role: .destructive) {
                clearAlsoArtworks = true
                clearAlsoMedals = true
                showFinalConfirm = true
            }
        } message: {
            Text(settings.language == .italian
                 ? "Questa azione non si puo annullare."
                 : "This action cannot be undone.")
        }
        .alert(
            settings.language == .italian ? "Conferma cancellazione" : "Confirm deletion",
            isPresented: $showFinalConfirm
        ) {
            Button(settings.language == .italian ? "Annulla" : "Cancel", role: .cancel) {}
            Button(settings.language == .italian ? "Conferma" : "Confirm", role: .destructive) {
                scoreStore.clearAll()
                if clearAlsoArtworks {
                    collection.clearAllUnlocked()
                }
                if clearAlsoMedals {
                    dailyStore.clearAllStats()
                }
            }
        } message: {
            Text(finalConfirmationText)
        }
    }

    private var finalConfirmationText: String {
        if settings.language == .italian {
            if clearAlsoMedals {
                return "Verranno rimossi punteggi, opere sbloccate e medaglie generali. Sei sicuro?"
            }
            return clearAlsoArtworks
            ? "Verranno rimossi i punteggi e anche le opere sbloccate. Sei sicuro?"
            : "Verranno rimossi solo i punteggi. Le opere sbloccate resteranno. Sei sicuro?"
        }
        if clearAlsoMedals {
            return "Scores, unlocked artworks, and general medals will be removed. Are you sure?"
        }
        return clearAlsoArtworks
        ? "Scores and unlocked artworks will be removed. Are you sure?"
        : "Only scores will be removed. Unlocked artworks will stay. Are you sure?"
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(settings.language == .italian ? "Storico" : "History")
                .font(.system(size: 22, weight: .bold, design: .rounded))
            Text(settings.language == .italian
                 ? "Grafico punteggi + record per modalità."
                 : "Score chart + records per mode.")
                .foregroundStyle(.secondary)
        }
    }

    private var globalProgressCard: some View {
        let pointsToNext = scoreStore.pointsToNextLevel()
        let progress = scoreStore.progressInCurrentLevel()

        return VStack(alignment: .leading, spacing: 10) {
            Text(settings.language == .italian ? "Progressione globale" : "Global Progress")
                .font(.system(size: 17, weight: .bold, design: .rounded))

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(settings.language == .italian ? "Punteggio totale" : "Total score")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                    Text("\(scoreStore.totalScore)")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.yellow)
            }

            Text(scoreStore.currentLevelTitle(language: settings.language))
                .font(.system(size: 18, weight: .bold, design: .rounded))

            ProgressView(value: progress)
                .tint(.blue)

            Text(
                pointsToNext == 0
                ? (settings.language == .italian ? "Livello massimo raggiunto" : "Max level reached")
                : (settings.language == .italian
                   ? "\(pointsToNext) punti al prossimo livello"
                   : "\(pointsToNext) points to next level")
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var museumJourneyCard: some View {
        NavigationLink {
            MuseumJourneyView()
                .environmentObject(settings)
                .environmentObject(scoreStore)
                .environmentObject(collection)
                .environmentObject(dailyStore)
                .environmentObject(discoveryStore)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.indigo.opacity(0.16))
                        .frame(width: 44, height: 44)
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.indigo)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(settings.language == .italian ? "Il tuo viaggio nel museo" : "Your museum journey")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text(settings.language == .italian ? "Scopri la prossima sala da sbloccare." : "Discover your next room to unlock.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var dailyMissionsCard: some View {
        let statuses = dailyMissionsStore.todayStatuses(language: settings.language)
        return VStack(alignment: .leading, spacing: 10) {
            Text(settings.language == .italian ? "Missioni giornaliere" : "Daily missions")
                .font(.system(size: 17, weight: .bold, design: .rounded))

            Text(
                settings.language == .italian
                    ? "Completate \(dailyMissionsStore.completedCount())/\(dailyMissionsStore.totalCount())"
                    : "Completed \(dailyMissionsStore.completedCount())/\(dailyMissionsStore.totalCount())"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)

            ForEach(statuses.prefix(4)) { mission in
                HStack {
                    Text(mission.title)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                    Spacer()
                    Text(mission.progressText)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(mission.isCompleted ? .green : .secondary)
                }
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func modeTitle(_ mode: QuizMode) -> String {
        switch (settings.language, mode) {
        case (.italian, .artist): return "Sfida Artista"
        case (.english, .artist): return "Artist Challenge"

        case (.italian, .style):  return "Sfida Stile"
        case (.english, .style):  return "Style Challenge"

        case (.italian, .period): return "Sfida Secolo"
        case (.english, .period): return "Century Challenge"

        case (.italian, .pro): return "Modalità Pro"
        case (.english, .pro): return "Pro Mode"

        case (.italian, .timeAttack): return "Assalto al Tempo"
        case (.english, .timeAttack): return "Time Attack"
        }
    }
}

// MARK: - ModeScoreSection (stesso file, così non hai errori di scope)

private struct ModeScoreSection: View {
    let title: String
    let color: Color
    let items: [ScoreEntry]       // last 10 (newest first)
    let bestScore: Int
    let bestStreak: Int
    let language: SettingsViewModel.Language

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {

            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Spacer()
                Circle().fill(color).frame(width: 10, height: 10)
            }

            statsRow

            if items.isEmpty {
                Text(language == .italian ? "Nessun punteggio ancora." : "No scores yet.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                chart
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            statPill(
                icon: "trophy.fill",
                label: language == .italian ? "Best" : "Best",
                value: "\(bestScore)",
                tint: color
            )

            statPill(
                icon: "flame.fill",
                label: language == .italian ? "Streak" : "Streak",
                value: "\(bestStreak)",
                tint: Color.red
            )

            Spacer()
        }
    }

    private func statPill(icon: String, label: String, value: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            Text("\(label):")
                .foregroundStyle(.secondary)
            Text(value)
                .foregroundStyle(.primary)
                .fontWeight(.bold)
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.thinMaterial)
        .clipShape(Capsule())
    }

    private var chart: some View {
        // dal più vecchio al più nuovo
        let ordered = items.sorted(by: { $0.date < $1.date })

        return Chart {
            ForEach(Array(ordered.enumerated()), id: \.element.id) { idx, e in
                BarMark(
                    x: .value("Game", idx + 1),
                    y: .value("Score", e.score)
                )
                .foregroundStyle(color)
                .cornerRadius(4)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .chartXAxis {
            AxisMarks(values: Array(1...max(1, ordered.count)))
        }
        .frame(height: 140)
        .padding(.top, 2)
    }
}
