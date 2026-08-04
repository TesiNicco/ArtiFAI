//
//  GameViewModel.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import Foundation
import UIKit
import Combine

struct CuriosityPopupData: Identifiable, Equatable {
    let id = UUID()
    let text: String
}

enum GamePhase: Equatable {
    case loading
    case playing
    case finished(isCorrect: Bool)
    case timeUp
    case error(String)
}

@MainActor
final class GameViewModel: ObservableObject {

    @Published private(set) var phase: GamePhase = .loading
    @Published private(set) var round: GameRound?
    @Published var selectedChoice: String? = nil

    // ✅ partita
    @Published private(set) var score: Int = 0
    @Published private(set) var streak: Int = 0
    @Published private(set) var bestStreak: Int = 0

    // ✅ multi-toast overlay (solo modalità classiche)
    @Published var toasts: [MotivationToast] = []

    // ✅ glow trigger su fiamma quando streak sale
    @Published private(set) var streakGlowNonce: Int = 0
    @Published private(set) var isBossModeActive = false

    var currentMode: QuizMode { mode }

    private let maxAttempts = 2
    @Published private(set) var attemptsUsed: Int = 0
    @Published private(set) var wrongChoiceToShow: String? = nil
    @Published private(set) var shakeNonce: Int = 0

    // ✅ anti-repeat
    private var recentArtworkIDs: [String] = []
    private let recentMax: Int = 12

    // Auto-advance (solo per modalità classiche)
    @Published private(set) var autoAdvanceScheduled = false
    @Published private(set) var autoAdvanceStart: Date? = nil
    @Published private(set) var autoAdvanceDelaySec: Double = 2.0
    private var autoAdvanceTask: Task<Void, Never>?

    // ✅ Time Attack
    @Published private(set) var timeRemaining: Int = 60
    private var timerTask: Task<Void, Never>?
    private var timeAttackAdvanceTask: Task<Void, Never>?

    // Curiosity popup
    @Published private(set) var curiosityPopup: CuriosityPopupData? = nil
    @Published private(set) var curiosityPopupAutoDismissScheduled = false
    @Published private(set) var curiosityPopupStart: Date? = nil
    @Published private(set) var curiosityPopupDurationSec: Double = 10.0
    private var curiosityPopupTask: Task<Void, Never>?
    private var artworksSinceCuriosity: Int = 0
    private var curiosityMinRounds: Int
    private var curiosityMaxRounds: Int
    private var curiosityNextThreshold: Int
    private var pendingAdvanceAfterCuriosity = false
    private var curiosityShownForCurrentResult = false

    private let repo: ArtworkRepository
    private let engine: GameEngine
    private var artworks: [ArtworkRecord] = []
    private let settings: SettingsViewModel
    private let mode: QuizMode
    private let collection: CollectionStore
    private let mistakes: MistakeStore
    private let curiosityStore: CuriosityStore
    private let dailyMissionsStore: DailyMissionsStore
    private let discoveryStore: DiscoveryStore
    private var pendingBossIntroToast = false
    private let successFeedback = UINotificationFeedbackGenerator()
    private let lightImpactFeedback = UIImpactFeedbackGenerator(style: .light)

    private static let curiosityMinKey = "artifai.curiosity.minRounds.v1"
    private static let curiosityMaxKey = "artifai.curiosity.maxRounds.v1"

    init(
        settings: SettingsViewModel,
        mode: QuizMode,
        collection: CollectionStore,
        mistakes: MistakeStore,
        curiosityStore: CuriosityStore,
        dailyMissionsStore: DailyMissionsStore,
        discoveryStore: DiscoveryStore,
        repo: ArtworkRepository,
        engine: GameEngine
    ) {
        let savedMin = UserDefaults.standard.object(forKey: Self.curiosityMinKey) as? Int ?? 2
        let savedMax = UserDefaults.standard.object(forKey: Self.curiosityMaxKey) as? Int ?? 5
        let clampedMin = max(1, min(savedMin, 12))
        let clampedMax = max(clampedMin, min(savedMax, 15))

        self.curiosityMinRounds = clampedMin
        self.curiosityMaxRounds = clampedMax
        self.curiosityNextThreshold = Int.random(in: clampedMin...clampedMax)
        self.settings = settings
        self.mode = mode
        self.collection = collection
        self.mistakes = mistakes
        self.curiosityStore = curiosityStore
        self.dailyMissionsStore = dailyMissionsStore
        self.discoveryStore = discoveryStore
        self.repo = repo
        self.engine = engine
    }

    convenience init(
        settings: SettingsViewModel,
        mode: QuizMode,
        collection: CollectionStore,
        mistakes: MistakeStore,
        curiosityStore: CuriosityStore,
        dailyMissionsStore: DailyMissionsStore,
        discoveryStore: DiscoveryStore
    ) {
        self.init(
            settings: settings,
            mode: mode,
            collection: collection,
            mistakes: mistakes,
            curiosityStore: curiosityStore,
            dailyMissionsStore: dailyMissionsStore,
            discoveryStore: discoveryStore,
            repo: BundleTSVArtworkRepository(),
            engine: GameEngine()
        )
    }

    deinit {
        timerTask?.cancel()
        autoAdvanceTask?.cancel()
        timeAttackAdvanceTask?.cancel()
        curiosityPopupTask?.cancel()
    }

    func start() {
        phase = .loading
        do {
            artworks = try repo.loadArtworks()

            // reset partita
            score = 0
            streak = 0
            bestStreak = 0
            attemptsUsed = 0
            wrongChoiceToShow = nil
            selectedChoice = nil
            toasts.removeAll()
            recentArtworkIDs.removeAll()
            artworksSinceCuriosity = 0
            curiosityNextThreshold = Int.random(in: curiosityMinRounds...curiosityMaxRounds)
            pendingAdvanceAfterCuriosity = false
            curiosityShownForCurrentResult = false
            isBossModeActive = false
            pendingBossIntroToast = false

            cancelAutoAdvance()
            cancelTimeAttackAdvance()
            stopTimeAttackTimer()
            dismissCuriosityPopup()

            if mode == .timeAttack {
                startTimeAttackTimer()
            }

            next()
        } catch {
            phase = .error("TSV not found or invalid.")
        }
    }

    func cleanup() {
        pendingAdvanceAfterCuriosity = false
        cancelAutoAdvance()
        cancelTimeAttackAdvance()
        stopTimeAttackTimer()
        dismissCuriosityPopup()
    }

    func next() {
        if mode == .timeAttack, case .timeUp = phase { return }

        cancelAutoAdvance()
        cancelTimeAttackAdvance()

        selectedChoice = nil
        wrongChoiceToShow = nil
        attemptsUsed = 0
        curiosityShownForCurrentResult = false
        if mode != .timeAttack { toasts.removeAll() }

        let recentSet = Set(recentArtworkIDs)
        let filtered = artworks.filter { !recentSet.contains($0.id) }
        let usable = filtered.isEmpty ? artworks : filtered

        let weightedArtwork: ArtworkRecord? = {
            guard settings.weaknessTrainerEnabled, mode != .timeAttack else { return nil }
            return pickWeightedArtwork(from: usable)
        }()

        let r: GameRound? = {
            if let weightedArtwork,
               let built = engine.makeRound(
                    from: usable,
                    language: settings.language,
                    mode: mode,
                    artwork: weightedArtwork
               ) {
                return built
            }

            return engine.makeRound(
                from: artworks,
                language: settings.language,
                mode: mode,
                excludingRecentIDs: recentSet
            )
        }()

        guard let r else {
            phase = .error("No artworks available.")
            return
        }

        round = r
        phase = .playing

        if pendingBossIntroToast {
            enqueueToast(
                text: settings.language == .italian ? "Entri in modalità Boss" : "Entering Boss mode",
                kind: .boss,
                duration: 1.3,
                priorityTop: true
            )
            pendingBossIntroToast = false
        }

        recentArtworkIDs.append(r.artwork.id)
        if recentArtworkIDs.count > recentMax {
            recentArtworkIDs.removeFirst(recentArtworkIDs.count - recentMax)
        }

        prefetchUpcomingImage(excludingID: r.artwork.id)
    }

    func advanceFromResult() {
        if case .finished = phase,
           mode != .timeAttack,
           !curiosityShownForCurrentResult,
           let previousArtwork = round?.artwork,
           maybePresentCuriosityIfNeeded(for: previousArtwork) {
            curiosityShownForCurrentResult = true
            return
        }
        next()
    }

    // Tap singolo = risposta
    func tapChoice(_ choice: String) {
        guard case .playing = phase else { return }
        selectedChoice = choice

        if mode == .timeAttack {
            submitTimeAttackTwoAttempts()
        } else {
            submitClassic()
        }
    }

    // MARK: - Classic submit (artist/style/period)

    private func submitClassic() {
        guard let r = round, let selected = selectedChoice else { return }
        let ok = engine.isCorrect(selected: selected, correct: r.correctAnswer)

        if ok {
            let wasNewUnlock = collection.unlock(r.artwork.id)
            if wasNewUnlock {
                discoveryStore.recordArtworkUnlock(id: r.artwork.id)
            }
            if settings.weaknessTrainerEnabled { mistakes.recordCorrect(artworkID: r.artwork.id) }

            successFeedback.prepare()
            successFeedback.notificationOccurred(.success)

            let previousBest = bestStreak
            let attemptNumber = attemptsUsed + 1
            attemptsUsed += 1

            streak += 1
            bestStreak = max(bestStreak, streak)

            let basePoints = 10 + min(streak, 10)
            var awardedPoints = (attemptNumber == 1) ? basePoints : max(1, basePoints / 2)
            if mode == .pro {
                awardedPoints = max(1, Int((Double(awardedPoints) * 1.2).rounded()))
            }
            if isBossModeActive {
                awardedPoints *= 2
            }
            score += awardedPoints

            wrongChoiceToShow = nil
            phase = .finished(isCorrect: true)

            let milestoneSet: Set<Int> = [2, 3, 4, 5, 7, 10]
            let isMilestone = milestoneSet.contains(streak)
            let isNewRecord = bestStreak > previousBest

            enqueueToast(text: streakTextITEN(streak), kind: .success, duration: isMilestone ? 1.1 : 0.9)

            if attemptNumber == 2 {
                enqueueToast(
                    text: settings.language == .italian ? "Giusto al 2° tentativo 👌" : "Correct on 2nd try 👌",
                    kind: .warning,
                    duration: 0.9,
                    priorityTop: false
                )
            }

            if isNewRecord, bestStreak >= 2 {
                enqueueToast(text: recordTextITEN(bestStreak), kind: .record, duration: 1.4, priorityTop: true)
            }

            if wasNewUnlock {
                let newlyUnlockedMedals = unlockedMedalNamesByCurrentArtwork(r.artwork)
                if !newlyUnlockedMedals.isEmpty {
                    discoveryStore.recordMedalUnlock(names: newlyUnlockedMedals)
                    for medalName in newlyUnlockedMedals {
                        let text = settings.language == .italian
                            ? "Nuova medaglia: \(medalName)"
                            : "New medal: \(medalName)"
                        enqueueToast(text: text, kind: .medal, duration: 1.35, priorityTop: true)
                    }
                }
            }

            if !isBossModeActive, streak >= 7 {
                isBossModeActive = true
                pendingBossIntroToast = true
            }

            let missionRewards = dailyMissionsStore.registerRound(
                mode: mode,
                isCorrect: true,
                streakAfterRound: streak,
                language: settings.language
            )
            applyMissionRewards(missionRewards)

            streakGlowNonce += 1
            scheduleAutoAdvanceIfNeeded()
            return
        }

        lightImpactFeedback.prepare()
        lightImpactFeedback.impactOccurred()

        attemptsUsed += 1
        shakeNonce += 1
        if settings.weaknessTrainerEnabled { mistakes.recordWrong(artworkID: r.artwork.id) }
        if isBossModeActive && attemptsUsed == 1 {
            isBossModeActive = false
            pendingBossIntroToast = false
            enqueueToast(
                text: settings.language == .italian ? "Modalità Boss terminata" : "Boss mode ended",
                kind: .boss,
                duration: 1.0,
                priorityTop: true
            )
        }

        if attemptsUsed < maxAttempts {
            wrongChoiceToShow = selected
            enqueueToast(text: missTextITEN(firstMiss: true), kind: .warning, duration: 1.1)
        } else {
            wrongChoiceToShow = selected
            streak = 0
            phase = .finished(isCorrect: false)
            let missionRewards = dailyMissionsStore.registerRound(
                mode: mode,
                isCorrect: false,
                streakAfterRound: streak,
                language: settings.language
            )
            applyMissionRewards(missionRewards)
            enqueueToast(text: missTextITEN(firstMiss: false), kind: .warning, duration: 1.3)
            scheduleAutoAdvanceIfNeeded()
        }
    }

    // MARK: - Time Attack submit (2 tentativi + highlight + next rapido)

    private func submitTimeAttackTwoAttempts() {
        guard let r = round, let selected = selectedChoice else { return }
        guard timeRemaining > 0 else {
            phase = .timeUp
            return
        }

        let ok = engine.isCorrect(selected: selected, correct: r.correctAnswer)

        if ok {
            // ✅ score = numero risposte corrette (anche al 2° tentativo vale 1)
            score += 1
            collection.unlock(r.artwork.id)
            if settings.weaknessTrainerEnabled { mistakes.recordCorrect(artworkID: r.artwork.id) }

            successFeedback.prepare()
            successFeedback.notificationOccurred(.success)

            attemptsUsed += 1
            wrongChoiceToShow = nil
            phase = .finished(isCorrect: true)

            // ✅ lascia vedere il verde per un attimo, poi next
            scheduleTimeAttackAdvanceSoon()
            return
        }

        // wrong
        lightImpactFeedback.prepare()
        lightImpactFeedback.impactOccurred()

        attemptsUsed += 1
        shakeNonce += 1
        wrongChoiceToShow = selected
        if settings.weaknessTrainerEnabled { mistakes.recordWrong(artworkID: r.artwork.id) }

        if attemptsUsed < maxAttempts {
            // ✅ resta in playing: seconda risposta abilitata
            // (mostri solo il rosso sulla scelta sbagliata)
            return
        } else {
            // ✅ dopo 2 errori: mostri anche il verde (corretta) e poi next
            phase = .finished(isCorrect: false)
            scheduleTimeAttackAdvanceSoon()
        }
    }

    private func scheduleTimeAttackAdvanceSoon() {
        cancelTimeAttackAdvance()
        timeAttackAdvanceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 350_000_000) // 0.35s
            guard mode == .timeAttack else { return }
            guard timeRemaining > 0 else { return }
            if case .timeUp = phase { return }
            next()
        }
    }

    private func cancelTimeAttackAdvance() {
        timeAttackAdvanceTask?.cancel()
        timeAttackAdvanceTask = nil
    }

    // MARK: - Toast queue

    private func enqueueToast(
        text: String,
        kind: MotivationToast.Kind,
        duration: Double = 1.2,
        priorityTop: Bool = false
    ) {
        let t = MotivationToast(text: text, kind: kind)

        if priorityTop { toasts.insert(t, at: 0) }
        else { toasts.append(t) }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            if let idx = toasts.firstIndex(of: t) { toasts.remove(at: idx) }
        }
    }

    private func streakTextITEN(_ s: Int) -> String {
        let it: [Int: String] = [
            1: "Ottimo!",
            2: "Bravo! 🔥",
            3: "Wow!",
            4: "Inarrestabile!",
            5: "Leggenda ✨",
            7: "Storico 👑",
            10: "Maestro d’arte 🎨"
        ]
        let en: [Int: String] = [
            1: "Nice!",
            2: "Great! 🔥",
            3: "Wow!",
            4: "On fire!",
            5: "Legendary ✨",
            7: "Historic 👑",
            10: "Art Master 🎨"
        ]

        switch settings.language {
        case .italian: return it[s] ?? "Continua così!"
        case .english: return en[s] ?? "Keep going!"
        }
    }

    private func recordTextITEN(_ s: Int) -> String {
        switch settings.language {
        case .italian: return "Nuovo record: streak \(s)! 🏆"
        case .english: return "New record: streak \(s)! 🏆"
        }
    }

    private func missTextITEN(firstMiss: Bool) -> String {
        if firstMiss {
            switch settings.language {
            case .italian: return "Ci sei quasi 🙂"
            case .english: return "So close 🙂"
            }
        } else {
            switch settings.language {
            case .italian: return "Accade anche ai migliori 😉"
            case .english: return "Happens to the best 😉"
            }
        }
    }

    private func applyMissionRewards(_ rewards: [DailyMissionReward]) {
        guard !rewards.isEmpty else { return }
        for reward in rewards {
            score += reward.bonusPoints
            let text: String
            switch settings.language {
            case .italian:
                text = "Missione completata: \(reward.title) • +\(reward.bonusPoints)"
            case .english:
                text = "Mission completed: \(reward.title) • +\(reward.bonusPoints)"
            }
            enqueueToast(text: text, kind: .medal, duration: 1.4, priorityTop: true)
        }
    }

    private func unlockedMedalNamesByCurrentArtwork(_ artwork: ArtworkRecord) -> [String] {
        var names: [String] = []

        let artistGroup = artworks.filter {
            normalizeMedalKey($0.displayArtist) == normalizeMedalKey(artwork.displayArtist)
        }
        if !artistGroup.isEmpty && artistGroup.allSatisfy({ collection.isUnlocked($0.id) }) {
            names.append(settings.language == .italian ? "Artista: \(artwork.displayArtist)" : "Artist: \(artwork.displayArtist)")
        }

        let styleName = artwork.displayStyle(language: settings.language)
        let styleGroup = artworks.filter {
            normalizeMedalKey($0.displayStyle(language: settings.language)) == normalizeMedalKey(styleName)
        }
        if !styleGroup.isEmpty && styleGroup.allSatisfy({ collection.isUnlocked($0.id) }) {
            names.append(settings.language == .italian ? "Stile: \(styleName)" : "Style: \(styleName)")
        }

        if let periodLabel = artwork.centuryLabel(language: settings.language) {
            let periodGroup = artworks.filter {
                $0.centuryLabel(language: settings.language) == periodLabel
            }
            if !periodGroup.isEmpty && periodGroup.allSatisfy({ collection.isUnlocked($0.id) }) {
                names.append(settings.language == .italian ? "Periodo: \(periodLabel)" : "Period: \(periodLabel)")
            }
        }

        return names
    }

    private func normalizeMedalKey(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCanonicalMapping
            .lowercased()
    }

    // MARK: - Auto-advance (solo classic)

    private func scheduleAutoAdvanceIfNeeded() {
        guard mode != .timeAttack else { return }
        guard settings.autoAdvanceEnabled else { return }

        autoAdvanceScheduled = true
        autoAdvanceTask?.cancel()

        autoAdvanceDelaySec = settings.autoAdvanceDelay
        autoAdvanceStart = Date()

        let delay = settings.autoAdvanceDelay
        autoAdvanceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard autoAdvanceScheduled else { return }
            advanceFromResult()
        }
    }

    func cancelAutoAdvance() {
        autoAdvanceScheduled = false
        autoAdvanceTask?.cancel()
        autoAdvanceTask = nil
        autoAdvanceStart = nil
    }

    // MARK: - UI helpers

    var canShowCorrectAnswer: Bool {
        // ✅ in timeAttack vogliamo mostrarlo (per 0.35s) dopo 2° tentativo o corretto
        if case .finished = phase { return true }
        return false
    }

    var isLocked: Bool {
        if case .finished = phase { return true }
        return false
    }

    // MARK: - Time Attack timer

    private func startTimeAttackTimer() {
        timerTask?.cancel()
        timeRemaining = 60

        timerTask = Task { @MainActor in
            while timeRemaining > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                timeRemaining -= 1
            }
            phase = .timeUp
            cancelAutoAdvance()
            cancelTimeAttackAdvance()
        }
    }

    private func stopTimeAttackTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func prefetchUpcomingImage(excludingID currentID: String) {
        let pool = artworks.filter { $0.id != currentID && !recentArtworkIDs.contains($0.id) }
        let candidate = (pool.isEmpty ? artworks.filter { $0.id != currentID } : pool).randomElement()
        guard let next = candidate else { return }
        ImageLoader.prefetchBundleImage(relativePath: next.file)
    }

    private func pickWeightedArtwork(from candidates: [ArtworkRecord]) -> ArtworkRecord? {
        guard !candidates.isEmpty else { return nil }

        let weighted: [(ArtworkRecord, Double)] = candidates.map { art in
            let w = 1.0 + (mistakes.weight(for: art.id) * 1.8)
            return (art, max(0.1, w))
        }

        let total = weighted.reduce(0.0) { $0 + $1.1 }
        guard total > 0 else { return candidates.randomElement() }

        var pick = Double.random(in: 0..<total)
        for (art, w) in weighted {
            pick -= w
            if pick <= 0 { return art }
        }
        return weighted.last?.0
    }

    // MARK: - Curiosity popup

    func dismissCuriosityPopup() {
        curiosityPopup = nil
        cancelCuriosityPopupAutoDismiss()
        if pendingAdvanceAfterCuriosity {
            pendingAdvanceAfterCuriosity = false
            next()
        }
    }

    func dismissCuriosityPopupStayOnArtwork() {
        pendingAdvanceAfterCuriosity = false
        curiosityPopup = nil
        cancelCuriosityPopupAutoDismiss()
    }

    func showMoreCuriosities() {
        curiosityMinRounds = max(1, curiosityMinRounds - 1)
        curiosityMaxRounds = max(curiosityMinRounds, curiosityMaxRounds - 1)
        persistCuriosityRange()
        curiosityNextThreshold = Int.random(in: curiosityMinRounds...curiosityMaxRounds)
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.prepare()
        impact.impactOccurred()
    }

    func showLessCuriosities() {
        curiosityMinRounds = min(12, curiosityMinRounds + 1)
        curiosityMaxRounds = min(15, max(curiosityMinRounds, curiosityMaxRounds + 1))
        persistCuriosityRange()
        curiosityNextThreshold = Int.random(in: curiosityMinRounds...curiosityMaxRounds)
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.prepare()
        impact.impactOccurred()
    }

    private func maybePresentCuriosityIfNeeded(for artwork: ArtworkRecord) -> Bool {
        guard mode != .timeAttack else { return false }

        artworksSinceCuriosity += 1
        guard artworksSinceCuriosity >= curiosityNextThreshold else { return false }
        guard let curiosityText = weightedCuriosityText(for: artwork) else { return false }

        curiosityPopup = CuriosityPopupData(text: curiosityText)
        artworksSinceCuriosity = 0
        curiosityNextThreshold = Int.random(in: curiosityMinRounds...curiosityMaxRounds)
        pendingAdvanceAfterCuriosity = true
        scheduleCuriosityPopupAutoDismiss()
        return true
    }

    private func weightedCuriosityText(for artwork: ArtworkRecord) -> String? {
        var pool: [(String, Double)] = []

        if let raw = artwork.curiosityFor(language: settings.language),
           let cleaned = cleanedCuriosity(raw) {
            pool.append((cleaned, 0.55))
        }

        let artistKey = {
            let a = artwork.artist.trimmingCharacters(in: .whitespacesAndNewlines)
            return a.isEmpty ? artwork.displayArtist : a
        }()
        let artistPool = curiosityStore.curiosities(type: .artist, key: artistKey, language: settings.language)
        if let pick = artistPool.compactMap(cleanedCuriosity).randomElement() {
            pool.append((pick, 0.23))
        }

        let styleKey = styleKey(for: artwork)
        let stylePool = curiosityStore.curiosities(type: .style, key: styleKey, language: settings.language)
        if let pick = stylePool.compactMap(cleanedCuriosity).randomElement() {
            pool.append((pick, 0.14))
        }

        let periodKey = periodKey(for: artwork)
        let periodPool = curiosityStore.curiosities(type: .period, key: periodKey, language: settings.language)
        if let pick = periodPool.compactMap(cleanedCuriosity).randomElement() {
            pool.append((pick, 0.08))
        }

        guard !pool.isEmpty else { return nil }
        return weightedPick(pool)
    }

    private func weightedPick(_ values: [(String, Double)]) -> String? {
        let total = values.reduce(0.0) { $0 + max(0, $1.1) }
        guard total > 0 else { return values.randomElement()?.0 }

        var r = Double.random(in: 0..<total)
        for (text, w) in values {
            r -= max(0, w)
            if r <= 0 {
                return text
            }
        }
        return values.last?.0
    }

    private func cleanedCuriosity(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }

        let normalized = trimmed
            .precomposedStringWithCanonicalMapping
            .lowercased()

        if normalized == "unknown" { return nil }
        if normalized.contains("unknown") { return nil }
        if normalized == "n/a" { return nil }
        if normalized.contains("sconosciut") { return nil }
        return trimmed
    }

    private func styleKey(for artwork: ArtworkRecord) -> String {
        let en = artwork.labelEN.trimmingCharacters(in: .whitespacesAndNewlines)
        if !en.isEmpty { return en }
        let it = artwork.labelIT.trimmingCharacters(in: .whitespacesAndNewlines)
        if !it.isEmpty { return it }
        return artwork.artisticStyle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func periodKey(for artwork: ArtworkRecord) -> String {
        if let c = artwork.centuryKey { return c }
        return artwork.period.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func scheduleCuriosityPopupAutoDismiss() {
        curiosityPopupAutoDismissScheduled = true
        curiosityPopupStart = Date()
        curiosityPopupTask?.cancel()

        let delay = curiosityPopupDurationSec
        curiosityPopupTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard curiosityPopupAutoDismissScheduled else { return }
            dismissCuriosityPopup()
        }
    }

    private func cancelCuriosityPopupAutoDismiss() {
        curiosityPopupAutoDismissScheduled = false
        curiosityPopupTask?.cancel()
        curiosityPopupTask = nil
        curiosityPopupStart = nil
    }

    private func persistCuriosityRange() {
        UserDefaults.standard.set(curiosityMinRounds, forKey: Self.curiosityMinKey)
        UserDefaults.standard.set(curiosityMaxRounds, forKey: Self.curiosityMaxKey)
    }
}
