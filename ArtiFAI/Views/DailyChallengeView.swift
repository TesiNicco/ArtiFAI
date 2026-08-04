//
//  DailyChallengeView.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import SwiftUI

private struct DailyQuestion: Identifiable {
    let id: String
    let artwork: ArtworkRecord
    let prompt: String
    let choices: [String]
    let correctAnswer: String
    let mode: QuizMode
}

private enum DailyChallengePhase: Equatable {
    case loading
    case playing
    case summary
    case alreadyCompleted
}

private struct DailySnapshot {
    let bestConsecutive: Int
    let perfectDays: Int
    let completedDays: Int
}

struct DailyChallengeView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var collection: CollectionStore
    @EnvironmentObject private var dailyStore: DailyChallengeStore
    @EnvironmentObject private var scoreStore: ScoreStore
    @EnvironmentObject private var discoveryStore: DiscoveryStore

    private let repo: ArtworkRepository = BundleTSVArtworkRepository()
    @State private var phase: DailyChallengePhase = .loading
    @State private var questions: [DailyQuestion] = []
    @State private var index = 0

    @State private var selectedChoice: String? = nil
    @State private var wrongChoiceToShow: String? = nil
    @State private var attemptsUsed = 0
    @State private var isLocked = false
    @State private var shakeNonce = 0

    @State private var score = 0
    @State private var streak = 0
    @State private var bestStreak = 0
    @State private var correctAnswers = 0

    @State private var autoAdvanceScheduled = false
    @State private var autoAdvanceStart: Date? = nil
    @State private var autoAdvanceDelaySec: Double = 2.0
    @State private var autoAdvanceTask: Task<Void, Never>? = nil

    @State private var showDescription = false
    @State private var earnedMedals: [String] = []
    @State private var hasLoaded = false

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 10) {
                content
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
        .navigationTitle(settings.language == .italian ? "Sfida del Giorno" : "Daily Challenge")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !hasLoaded else { return }
            hasLoaded = true
            boot()
        }
        .onDisappear {
            cancelAutoAdvance()
        }
        .sheet(isPresented: $showDescription) {
            if let q = currentQuestion {
                ArtworkDescriptionSheet(artwork: q.artwork)
                    .environmentObject(settings)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .loading:
            ProgressView(L10n.loading(settings.language))
                .padding(.top, 34)
        case .alreadyCompleted:
            DailyCompletionCelebrationView(
                language: settings.language,
                allCorrect: (dailyStore.todayCorrectCount ?? 0) == 3,
                isAlreadyCompleted: true
            )
            summaryCard
            recentCalendarCard
        case .summary:
            DailyCompletionCelebrationView(
                language: settings.language,
                allCorrect: correctAnswers == 3,
                isAlreadyCompleted: false
            )
            summaryCard
            recentCalendarCard
            if !earnedMedals.isEmpty {
                earnedMedalsCard
            }
        case .playing:
            if let q = currentQuestion {
                DailyArtworkCard(
                    artwork: q.artwork,
                    questionMode: q.mode,
                    language: settings.language,
                    score: score,
                    streak: streak
                )

                MultipleChoiceCard(
                    prompt: q.prompt,
                    choices: q.choices,
                    phase: isLocked ? .finished(isCorrect: isCurrentSelectionCorrect) : .playing,
                    correctAnswer: q.correctAnswer,
                    wrongChoiceToShow: wrongChoiceToShow,
                    showCorrectAnswer: isLocked,
                    isLocked: isLocked,
                    onTapChoice: tapChoice
                )
                .modifier(ShakeEffect(animatableData: CGFloat(shakeNonce)))
                .animation(.default, value: shakeNonce)

                actionButtons
            }
        }
    }

    private var currentQuestion: DailyQuestion? {
        guard index >= 0, index < questions.count else { return nil }
        return questions[index]
    }

    private var isCurrentSelectionCorrect: Bool {
        guard let q = currentQuestion, let s = selectedChoice else { return false }
        return normalize(s) == normalize(q.correctAnswer)
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                cancelAutoAdvance()
                showDescription = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "text.book.closed")
                    Text(L10n.infoButton(settings.language))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(.orange)
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
            }
            .buttonStyle(.bordered)
            .tint(.orange)
            .disabled(!isLocked)

            Button {
                cancelAutoAdvance()
                advanceAfterLock()
            } label: {
                AutoAdvanceProgressButtonLabel(
                    title: index == questions.count - 1
                        ? (settings.language == .italian ? "Riepilogo" : "Summary")
                        : L10n.buttonNext(settings.language),
                    isActive: autoAdvanceScheduled,
                    start: autoAdvanceStart,
                    duration: autoAdvanceDelaySec
                )
            }
            .buttonStyle(.plain)
            .disabled(!isLocked)
        }
        .frame(maxWidth: .infinity)
    }

    private var alreadyDoneCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(settings.language == .italian ? "Sfida gia completata oggi" : "Challenge already completed today")
                .font(.system(size: 22, weight: .bold, design: .rounded))
            Text(settings.language == .italian ? "Torna domani per 3 nuove domande." : "Come back tomorrow for 3 new questions.")
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var summaryCard: some View {
        let wrong = max(0, 3 - correctAnswers)
        let allCorrect = correctAnswers == 3

        return VStack(alignment: .leading, spacing: 12) {
            if allCorrect {
                Text(settings.language == .italian ? "Perfetto! 3 su 3!" : "Perfect! 3 out of 3!")
                    .font(.custom("MarkerFelt-Wide", size: 42))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .pink, .red],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            } else {
                Text(settings.language == .italian ? "Riepilogo Sfida Giornaliera" : "Daily Challenge Summary")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
            }

            HStack(spacing: 10) {
                statPill(
                    icon: "checkmark.seal.fill",
                    label: settings.language == .italian ? "Corrette" : "Correct",
                    value: "\(correctAnswers)",
                    tint: .green
                )
                statPill(
                    icon: "xmark.octagon.fill",
                    label: settings.language == .italian ? "Sbagliate" : "Wrong",
                    value: "\(wrong)",
                    tint: .red
                )
            }

            HStack(spacing: 10) {
                statPill(
                    icon: "bolt.fill",
                    label: settings.language == .italian ? "Punti" : "Points",
                    value: "\(score)",
                    tint: .blue
                )
                Spacer()
            }

            Text(
                settings.language == .italian
                ? "Streak corrente: \(dailyStore.consecutiveDays) giorni (best: \(dailyStore.bestConsecutiveDays))"
                : "Current streak: \(dailyStore.consecutiveDays) days (best: \(dailyStore.bestConsecutiveDays))"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(
            allCorrect
                ? LinearGradient(colors: [.yellow.opacity(0.4), .orange.opacity(0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
                : LinearGradient(colors: [.clear, .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var recentCalendarCard: some View {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.startOfDay(for: Date())
        let comps = cal.dateComponents([.year, .month], from: today)
        let firstOfMonth = cal.date(from: comps) ?? today
        let monthDays = monthGridDates(for: firstOfMonth, calendar: cal)
        let weekdayHeaders = weekdaySymbols(calendar: cal)

        return VStack(alignment: .leading, spacing: 10) {
            Text(monthYearTitle(from: firstOfMonth))
                .font(.system(size: 19, weight: .bold, design: .rounded))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(weekdayHeaders, id: \.self) { symbol in
                    Text(symbol)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 2)
                }

                ForEach(Array(monthDays.enumerated()), id: \.offset) { _, day in
                    if let d = day {
                        let key = dailyStore.utcDayKey(for: d)
                        let played = dailyStore.completedByDay[key] != nil

                        Text("\(cal.component(.day, from: d))")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(played ? Color.green.opacity(0.85) : Color.red.opacity(0.8))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    } else {
                        Color.clear
                            .frame(height: 28)
                    }
                }
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var earnedMedalsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(settings.language == .italian ? "Nuove medaglie" : "New medals")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            ForEach(earnedMedals, id: \.self) { medal in
                HStack(spacing: 8) {
                    Image(systemName: "medal.fill")
                        .foregroundStyle(.yellow)
                    Text(medal)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                }
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func statPill(icon: String, label: String, value: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(tint)
            Text("\(label):").foregroundStyle(.secondary)
            Text(value).fontWeight(.bold)
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.thinMaterial)
        .clipShape(Capsule())
    }

    private func boot() {
        if dailyStore.hasCompletedToday {
            correctAnswers = dailyStore.todayCorrectCount ?? 0
            phase = .alreadyCompleted
            return
        }
        buildQuestionsForToday()
        phase = questions.count == 3 ? .playing : .loading
    }

    private func tapChoice(_ choice: String) {
        guard phase == .playing, !isLocked, let q = currentQuestion else { return }

        selectedChoice = choice
        attemptsUsed += 1

        let isCorrect = normalize(choice) == normalize(q.correctAnswer)
        if isCorrect {
            let previousBest = bestStreak
            streak += 1
            bestStreak = max(bestStreak, streak)
            correctAnswers += 1
            let wasNewUnlock = collection.unlock(q.artwork.id)
            if wasNewUnlock {
                discoveryStore.recordArtworkUnlock(id: q.artwork.id)
            }

            let basePoints = 10 + min(streak, 10)
            let awarded = (attemptsUsed == 1) ? basePoints : max(1, basePoints / 2)
            score += awarded
            _ = scoreStore.addCumulative(points: awarded)

            if bestStreak > previousBest {
                let gen = UINotificationFeedbackGenerator()
                gen.prepare()
                gen.notificationOccurred(.success)
            }

            wrongChoiceToShow = nil
            isLocked = true
            scheduleAutoAdvance()
            return
        }

        if attemptsUsed == 1 {
            wrongChoiceToShow = choice
            shakeNonce += 1
            return
        }

        wrongChoiceToShow = choice
        streak = 0
        isLocked = true
        shakeNonce += 1
        scheduleAutoAdvance()
    }

    private func advanceAfterLock() {
        guard phase == .playing, isLocked else { return }
        if index < questions.count - 1 {
            index += 1
            resetQuestionState()
            return
        }
        finishChallengeAndShowSummary()
    }

    private func resetQuestionState() {
        selectedChoice = nil
        wrongChoiceToShow = nil
        attemptsUsed = 0
        isLocked = false
    }

    private func finishChallengeAndShowSummary() {
        let before = DailySnapshot(
            bestConsecutive: dailyStore.bestConsecutiveDays,
            perfectDays: dailyStore.perfectDaysCount,
            completedDays: dailyStore.totalCompletedDays
        )

        dailyStore.markTodayCompleted(correctCount: correctAnswers)

        let after = DailySnapshot(
            bestConsecutive: dailyStore.bestConsecutiveDays,
            perfectDays: dailyStore.perfectDaysCount,
            completedDays: dailyStore.totalCompletedDays
        )

        earnedMedals = newGeneralMedals(before: before, after: after, allCorrect: correctAnswers == 3)
        discoveryStore.recordMedalUnlock(names: earnedMedals)
        phase = .summary
    }

    private func scheduleAutoAdvance() {
        cancelAutoAdvance()
        autoAdvanceScheduled = true
        autoAdvanceDelaySec = settings.autoAdvanceDelay
        autoAdvanceStart = Date()
        let delay = autoAdvanceDelaySec
        autoAdvanceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard autoAdvanceScheduled else { return }
            advanceAfterLock()
        }
    }

    private func cancelAutoAdvance() {
        autoAdvanceScheduled = false
        autoAdvanceTask?.cancel()
        autoAdvanceTask = nil
        autoAdvanceStart = nil
    }

    private func newGeneralMedals(before: DailySnapshot, after: DailySnapshot, allCorrect: Bool) -> [String] {
        var out: [String] = []

        let streakThresholds = [1, 2, 3, 5, 7, 10]
        for t in streakThresholds where before.bestConsecutive < t && after.bestConsecutive >= t {
            out.append(settings.language == .italian ? "Streak giornaliera x\(t)" : "Daily streak x\(t)")
        }

        let perfectThresholds = [1, 3, 5, 10]
        for t in perfectThresholds where before.perfectDays < t && after.perfectDays >= t {
            out.append(settings.language == .italian ? "3/3 perfette x\(t)" : "Perfect 3/3 x\(t)")
        }

        let completedThresholds = [1, 3, 7, 14, 30]
        for t in completedThresholds where before.completedDays < t && after.completedDays >= t {
            out.append(settings.language == .italian ? "Sfide giornaliere x\(t)" : "Daily challenges x\(t)")
        }

        if allCorrect && !out.contains(where: { $0.contains("3/3") }) {
            out.append(settings.language == .italian ? "Giornata perfetta!" : "Perfect daily run!")
        }
        return out
    }

    private func buildQuestionsForToday() {
        let artworks = (try? repo.loadArtworks()) ?? []
        guard !artworks.isEmpty else {
            questions = []
            return
        }

        let dayKey = dailyStore.utcDayKey()
        let modes: [QuizMode] = [.artist, .style, .period]
        questions = modes.compactMap { mode in
            makeDeterministicQuestion(mode: mode, dayKey: dayKey, artworks: artworks.sorted { $0.id < $1.id })
        }
    }

    private func makeDeterministicQuestion(mode: QuizMode, dayKey: String, artworks: [ArtworkRecord]) -> DailyQuestion? {
        let seed = stableHash("\(dayKey)|\(mode.rawValue)")
        guard !artworks.isEmpty else { return nil }
        let start = seed % artworks.count

        for offset in 0..<artworks.count {
            let idx = (start + offset) % artworks.count
            let candidate = artworks[idx]
            if let q = buildQuestion(artwork: candidate, mode: mode, artworks: artworks, seed: seed + idx) {
                return q
            }
        }
        return nil
    }

    private func buildQuestion(artwork: ArtworkRecord, mode: QuizMode, artworks: [ArtworkRecord], seed: Int) -> DailyQuestion? {
        let prompt: String
        let correct: String
        let pool: [String]

        switch mode {
        case .artist:
            prompt = L10n.quizPromptArtist(settings.language)
            correct = artwork.displayArtist
            pool = artworks.map { $0.displayArtist }
        case .style:
            prompt = L10n.quizPromptStyle(settings.language)
            correct = artwork.displayStyle(language: settings.language)
            pool = artworks.map { $0.displayStyle(language: settings.language) }
        case .period:
            prompt = L10n.quizPromptCentury(settings.language)
            guard let c = artwork.centuryLabel(language: settings.language) else { return nil }
            correct = c
            pool = artworks.compactMap { $0.centuryLabel(language: settings.language) }
        case .pro:
            return nil
        case .timeAttack:
            return nil
        }

        let correctClean = correct.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isUsable(correctClean) else { return nil }

        let distractors = pool
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { isUsable($0) && normalize($0) != normalize(correctClean) }
            .uniquedByNormalize()

        guard distractors.count >= 3 else { return nil }

        var choices = Array(distractors.prefix(3))
        choices.append(correctClean)
        choices = deterministicShuffle(choices, seed: seed)

        return DailyQuestion(
            id: "\(mode.rawValue)|\(artwork.id)",
            artwork: artwork,
            prompt: prompt,
            choices: choices,
            correctAnswer: correctClean,
            mode: mode
        )
    }

    private func isUsable(_ s: String) -> Bool {
        let n = normalize(s)
        if n.isEmpty { return false }
        if n == "unknown" || n == "n/a" { return false }
        return !n.contains("unknown")
    }

    private func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCanonicalMapping
            .lowercased()
    }

    private func stableHash(_ s: String) -> Int {
        var h = 5381
        for b in s.utf8 {
            h = ((h << 5) &+ h) &+ Int(b)
        }
        return abs(h)
    }

    private func deterministicShuffle(_ arr: [String], seed: Int) -> [String] {
        var out = arr
        guard out.count > 1 else { return out }
        var state = max(1, seed)

        func nextRand(_ max: Int) -> Int {
            state = (1103515245 &* state &+ 12345) & 0x7fffffff
            return state % max
        }

        for i in stride(from: out.count - 1, through: 1, by: -1) {
            let j = nextRand(i + 1)
            if i != j {
                out.swapAt(i, j)
            }
        }
        return out
    }

    private func monthYearTitle(from date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = settings.language == .italian ? Locale(identifier: "it_IT") : Locale(identifier: "en_US")
        fmt.dateFormat = "LLLL yyyy"
        let t = fmt.string(from: date)
        return t.prefix(1).uppercased() + t.dropFirst()
    }

    private func weekdaySymbols(calendar: Calendar) -> [String] {
        let fmt = DateFormatter()
        fmt.locale = settings.language == .italian ? Locale(identifier: "it_IT") : Locale(identifier: "en_US")
        let base = fmt.shortStandaloneWeekdaySymbols ?? fmt.shortWeekdaySymbols ?? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        // DateFormatter weekday symbols are always Sunday-first; rotate to Monday-first.
        let mondayFirst = Array(base.dropFirst()) + [base.first ?? "Sun"]
        return mondayFirst.map { String($0.prefix(2)).uppercased() }
    }

    private func monthGridDates(for firstOfMonth: Date, calendar: Calendar) -> [Date?] {
        guard let monthRange = calendar.range(of: .day, in: .month, for: firstOfMonth) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: firstOfMonth) // 1=Sun ... 7=Sat
        let mondayBased = (firstWeekday + 5) % 7 // Mon=0 ... Sun=6
        let leading = mondayBased

        var result: [Date?] = Array(repeating: nil, count: leading)
        for day in monthRange {
            if let d = calendar.date(byAdding: .day, value: day - 1, to: firstOfMonth) {
                result.append(d)
            }
        }
        while result.count % 7 != 0 {
            result.append(nil)
        }
        return result
    }
}

private struct DailyArtworkCard: View {
    let artwork: ArtworkRecord
    let questionMode: QuizMode
    let language: SettingsViewModel.Language
    let score: Int
    let streak: Int
    @EnvironmentObject private var settings: SettingsViewModel
    @State private var showZoom = false
    private let imageBoxHeight: CGFloat = 248
    private let metadataBlockHeight: CGFloat = 78

    var body: some View {
        PrimaryCard {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.ultraThinMaterial)

                    if let uiImage = ImageLoader.loadBundleImage(relativePath: artwork.file) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                            .padding(10)
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Text(L10n.imageNotFound(language))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                    }
                }
                .frame(height: imageBoxHeight)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
                .onTapGesture { showZoom = true }

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(artwork.displayTitle(language: language))
                            .font(.headline)
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                            .allowsTightening(true)

                        VStack(alignment: .leading, spacing: 3) {
                            if questionMode == .style {
                                Text(artwork.displayPeriod)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                Text(artwork.displayArtist)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            } else if questionMode == .period {
                                Text(artwork.displayArtist)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(artwork.displayPeriod)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }

                            if let loc = artwork.displayLocation {
                                Text(loc)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }

                            if let lic = artwork.displayLicenseLine {
                                Text(lic)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(height: metadataBlockHeight, alignment: .topLeading)

                    Spacer()

                    HStack(spacing: 8) {
                        Label("\(score)", systemImage: "star.fill")
                            .foregroundStyle(.blue)
                        Label("\(streak)", systemImage: streak >= 2 ? "flame.fill" : "flame")
                            .foregroundStyle(.red)
                    }
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                }
            }
        }
        .fullScreenCover(isPresented: $showZoom) {
            ArtworkZoomView(artwork: artwork)
                .environmentObject(settings)
        }
    }
}

private struct DailyCompletionCelebrationView: View {
    let language: SettingsViewModel.Language
    let allCorrect: Bool
    let isAlreadyCompleted: Bool
    @State private var animate = false
    @State private var pulse = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.pink.opacity(0.28), Color.orange.opacity(0.26), Color.blue.opacity(0.24), Color.green.opacity(0.22)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            ForEach(0..<30, id: \.self) { i in
                Circle()
                    .fill(particleColor(i).opacity(0.9))
                    .frame(width: CGFloat(6 + (i % 4) * 3), height: CGFloat(6 + (i % 4) * 3))
                    .offset(
                        x: CGFloat((i * 23) % 310) - 155,
                        y: animate ? CGFloat(-56 - (i % 10) * 7) : CGFloat(40 + (i % 10) * 5)
                    )
                    .animation(
                        .easeInOut(duration: 0.95 + Double(i) * 0.04).repeatForever(autoreverses: true),
                        value: animate
                    )
            }

            ForEach(0..<8, id: \.self) { i in
                Image(systemName: "sparkles")
                    .font(.system(size: CGFloat(12 + (i % 3) * 4), weight: .bold))
                    .foregroundStyle(particleColor(i * 2))
                    .scaleEffect(pulse ? 1.18 : 0.84)
                    .opacity(pulse ? 1.0 : 0.45)
                    .offset(
                        x: CGFloat(-130 + (i * 36)),
                        y: CGFloat(-26 + ((i % 2 == 0) ? -8 : 10))
                    )
                    .animation(
                        .easeInOut(duration: 0.6 + Double(i) * 0.05).repeatForever(autoreverses: true),
                        value: pulse
                    )
            }

            HStack(spacing: 18) {
                Text("🎈")
                Text("🎉")
                Text("🎈")
            }
            .font(.system(size: 28))
            .offset(y: animate ? -46 : -32)
            .animation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true), value: animate)

            VStack(spacing: 8) {
                Text(titleText)
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .multilineTextAlignment(.center)

                Text(subtitleText)
                    .font(.system(size: isAlreadyCompleted ? 17 : 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 14)
        }
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onAppear {
            animate = true
            pulse = true
        }
    }

    private func particleColor(_ idx: Int) -> Color {
        let palette: [Color] = allCorrect
            ? [.yellow, .orange, .pink, .red, .purple]
            : [.blue, .green, .teal, .mint, .indigo]
        return palette[idx % palette.count]
    }

    private var titleText: String {
        if isAlreadyCompleted {
            return language == .italian
                ? "Sfida di oggi gia completata!"
                : "Today's challenge already completed!"
        }
        if allCorrect {
            return language == .italian ? "Grande! Sfida perfetta!" : "Awesome! Perfect challenge!"
        }
        return language == .italian ? "Sfida completata!" : "Challenge completed!"
    }

    private var subtitleText: String {
        if isAlreadyCompleted {
            return language == .italian
                ? "Torna domani per un nuovo round."
                : "Come back tomorrow for a new round."
        }
        return language == .italian
            ? "Hai chiuso la sfida giornaliera di oggi."
            : "You finished today's daily challenge."
    }
}

private extension Array where Element == String {
    func uniquedByNormalize() -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for s in self {
            let key = s.trimmingCharacters(in: .whitespacesAndNewlines)
                .precomposedStringWithCanonicalMapping
                .lowercased()
            if key.isEmpty || seen.contains(key) { continue }
            seen.insert(key)
            out.append(s)
        }
        return out
    }
}
