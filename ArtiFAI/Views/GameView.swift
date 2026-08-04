//
//  GameView.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import SwiftUI

struct GameView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var scoreStore: ScoreStore

    @StateObject private var vm: GameViewModel

    @State private var showDescription = false
    @State private var pulseInfoButton = false
    @State private var infoHintVisible = false
    @State private var syncedGameScore = 0
    @State private var levelUpEvent: LevelUpEvent? = nil
    @State private var levelUpAutoDismissTask: Task<Void, Never>? = nil
    @State private var levelUpAutoDismissStart: Date? = nil
    private let levelUpAutoDismissDurationSec: Double = 10.0

    // ✅ QUI riceviamo collection come parametro, NON da Environment
    init(
        settings: SettingsViewModel,
        mode: QuizMode,
        collection: CollectionStore,
        mistakes: MistakeStore,
        curiosityStore: CuriosityStore,
        dailyMissionsStore: DailyMissionsStore,
        discoveryStore: DiscoveryStore
    ) {
        _vm = StateObject(
            wrappedValue: GameViewModel(
                settings: settings,
                mode: mode,
                collection: collection,
                mistakes: mistakes,
                curiosityStore: curiosityStore,
                dailyMissionsStore: dailyMissionsStore,
                discoveryStore: discoveryStore
            )
        )
    }

    var body: some View {
        ZStack {
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 10) {
                    content
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .disabled(vm.curiosityPopup != nil || levelUpEvent != nil)

            if let popup = vm.curiosityPopup {
                CuriosityPopupOverlay(
                    text: popup.text,
                    language: settings.language,
                    isAutoDismissActive: vm.curiosityPopupAutoDismissScheduled,
                    autoDismissStart: vm.curiosityPopupStart,
                    autoDismissDuration: vm.curiosityPopupDurationSec,
                    onMore: { vm.showMoreCuriosities() },
                    onLess: { vm.showLessCuriosities() },
                    onBackToArtwork: { vm.dismissCuriosityPopupStayOnArtwork() },
                    onSkip: { vm.dismissCuriosityPopup() }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(10)
            }

            if let event = levelUpEvent {
                LevelUpOverlay(
                    event: event,
                    language: settings.language,
                    isAutoDismissActive: levelUpAutoDismissStart != nil,
                    autoDismissStart: levelUpAutoDismissStart,
                    autoDismissDuration: levelUpAutoDismissDurationSec,
                    onDismiss: dismissLevelUpOverlay
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(20)
            }
        }
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if vm.currentMode != .timeAttack, vm.isBossModeActive {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("B")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.black.opacity(0.92)))
                        .accessibilityLabel("Boss mode")
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: vm.curiosityPopup != nil)
        .animation(.easeInOut(duration: 0.2), value: levelUpEvent != nil)
        .onAppear {
            syncedGameScore = vm.score
            if vm.round == nil { vm.start() }
        }
        .onDisappear {
            levelUpAutoDismissTask?.cancel()
            levelUpAutoDismissTask = nil
            levelUpAutoDismissStart = nil
            // stop timers/tasks
            vm.cleanup()

            // salva score (anche timeAttack)
            scoreStore.add(mode: vm.currentMode, score: vm.score, streakBest: vm.bestStreak)
        }
        .onChange(of: vm.isLocked) { _, locked in
            guard locked else { return }
            // “pulse” Info
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                withAnimation(.easeInOut(duration: 0.25)) { pulseInfoButton = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation(.easeInOut(duration: 0.25)) { pulseInfoButton = false }
                }
            }
        }
        .onChange(of: vm.score) { _, newValue in
            syncCumulativeScoreIfNeeded(newValue)
        }
        .sheet(isPresented: $showDescription) {
            if let r = vm.round {
                ArtworkDescriptionSheet(artwork: r.artwork)
                    .environmentObject(settings)
            }
        }
    }

    private var navigationTitle: String {
        switch vm.currentMode {
        case .artist: return settings.language == .italian ? "Sfida Artista" : "Artist Challenge"
        case .style: return settings.language == .italian ? "Sfida Stile" : "Style Challenge"
        case .period: return settings.language == .italian ? "Sfida Periodo" : "Period Challenge"
        case .pro: return settings.language == .italian ? "Modalità Pro" : "Pro Mode"
        case .timeAttack: return settings.language == .italian ? "Sfida a tempo" : "Time Attack"
        }
    }

    @ViewBuilder
    private var content: some View {
        switch vm.phase {
        case .loading:
            ProgressView(L10n.loading(settings.language))
                .padding(.top, 40)

        case .error:
            VStack(spacing: 12) {
                Text(L10n.errorTitle(settings.language))
                    .font(.title2.bold())
                Button(L10n.retry(settings.language)) {
                    vm.start()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.top, 30)

        case .timeUp:
            timeUpView

        default:
            if let r = vm.round {

                if vm.currentMode == .timeAttack {
                    TimeAttackHUD(
                        timeRemaining: vm.timeRemaining,
                        score: vm.score,
                        language: settings.language
                    )
                }

                ZStack(alignment: .top) {
                    ArtworkImageCard(artwork: r.artwork)
                        .environmentObject(vm)
                        .transaction { $0.animation = nil }

                    // toasts solo in modalità classiche
                    if vm.currentMode != .timeAttack {
                        VStack(spacing: 8) {
                            ForEach(vm.toasts) { t in
                                MotivationToastView(toast: t)
                                    .transition(.move(edge: .top).combined(with: .opacity))
                            }
                        }
                        .padding(.top, 10)
                        .animation(.spring(response: 0.32, dampingFraction: 0.88), value: vm.toasts)
                    }
                }

                MultipleChoiceCard(
                    prompt: r.prompt,
                    choices: r.choices,
                    phase: vm.phase,
                    correctAnswer: r.correctAnswer,
                    wrongChoiceToShow: vm.wrongChoiceToShow,
                    showCorrectAnswer: vm.canShowCorrectAnswer,
                    isLocked: vm.isLocked,
                    onTapChoice: { vm.tapChoice($0) }
                )
                .modifier(ShakeEffect(animatableData: CGFloat(vm.shakeNonce)))
                .animation(.default, value: vm.shakeNonce)

                if vm.currentMode != .timeAttack {
                    actionButtons
                } else {
                    // niente bottoni in time attack
                    Spacer(minLength: 6)
                }
            }
        }
    }

    private func syncCumulativeScoreIfNeeded(_ newValue: Int) {
        if newValue < syncedGameScore {
            syncedGameScore = newValue
            return
        }

        let delta = newValue - syncedGameScore
        guard delta > 0 else { return }

        if let event = scoreStore.addCumulative(points: delta) {
            presentLevelUp(event)
        }
        syncedGameScore = newValue
    }

    private func presentLevelUp(_ event: LevelUpEvent) {
        levelUpAutoDismissTask?.cancel()
        levelUpEvent = event
        levelUpAutoDismissStart = Date()

        levelUpAutoDismissTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(levelUpAutoDismissDurationSec * 1_000_000_000))
            dismissLevelUpOverlay()
        }
    }

    private func dismissLevelUpOverlay() {
        levelUpAutoDismissTask?.cancel()
        levelUpAutoDismissTask = nil
        levelUpAutoDismissStart = nil
        levelUpEvent = nil
    }

    // MARK: - Time Up View

    private var timeUpView: some View {
        VStack(spacing: 14) {
            Image(systemName: "timer")
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(.orange)

            Text(settings.language == .italian ? "Tempo scaduto!" : "Time's up!")
                .font(.system(size: 26, weight: .bold, design: .rounded))

            Text(settings.language == .italian
                 ? "Risposte corrette: \(vm.score)"
                 : "Correct answers: \(vm.score)")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)

            Button {
                vm.start()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.clockwise.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                    Text(settings.language == .italian ? "Rigioca" : "Play again")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 18)
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 26)
    }

    // MARK: - Action Buttons (classic only)

    private var actionButtons: some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                let infoEnabled = vm.isLocked

                Button {
                    if infoEnabled {
                        vm.cancelAutoAdvance()
                        showDescription = true
                    } else {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            infoHintVisible = true
                        }
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 1_500_000_000)
                            withAnimation(.easeInOut(duration: 0.18)) {
                                infoHintVisible = false
                            }
                        }
                    }
                } label: {
                    ZStack {
                        Capsule()
                            .fill(infoEnabled ? Color.orange.opacity(0.34) : Color.orange.opacity(0.14))

                        HStack(spacing: 6) {
                            Image(systemName: "text.book.closed")
                                .font(.system(size: 14, weight: .semibold))
                            Text(L10n.infoButton(settings.language))
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 12)
                    }
                    .opacity(pulseInfoButton ? 1.0 : 0.88)
                    .frame(height: 38)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color.orange.opacity(0.25), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    vm.cancelAutoAdvance()
                    vm.advanceFromResult()
                } label: {
                    AutoAdvanceProgressButtonLabel(
                        title: L10n.buttonNext(settings.language),
                        isActive: vm.autoAdvanceScheduled,
                        start: vm.autoAdvanceStart,
                        duration: vm.autoAdvanceDelaySec,
                        fixedHeight: 38
                    )
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)

            if infoHintVisible {
                Text(settings.language == .italian
                     ? "Il pulsante Info si attiva dopo una risposta"
                     : "Info button will be enabled after an answer is given")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }
        }
    }
}

private struct LevelUpOverlay: View {
    let event: LevelUpEvent
    let language: SettingsViewModel.Language
    let isAutoDismissActive: Bool
    let autoDismissStart: Date?
    let autoDismissDuration: Double
    let onDismiss: () -> Void
    @State private var floatPhase = false
    @State private var confettiPhase = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.yellow.opacity(0.30),
                                Color.orange.opacity(0.24),
                                Color.pink.opacity(0.18)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .background(.ultraThinMaterial)
                    .ignoresSafeArea()

                ZStack {
                    ForEach(0..<24, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(balloonColor(i).opacity(0.9))
                            .frame(width: 8, height: 12)
                            .rotationEffect(.degrees(confettiPhase ? 360 : 0))
                            .offset(
                                x: CGFloat((i * 19) % 240) - 120,
                                y: confettiPhase ? CGFloat(-170 - ((i * 17) % 140)) : CGFloat(40 + (i % 7) * 18)
                            )
                            .animation(
                                .easeInOut(duration: 1.2 + Double(i) * 0.03).repeatForever(autoreverses: true),
                                value: confettiPhase
                            )
                    }
                }
                .frame(height: 160)
                .offset(y: -240)

                ZStack {
                    ForEach(0..<18, id: \.self) { i in
                        Circle()
                            .fill(balloonColor(i).opacity(0.85))
                            .frame(width: 16 + CGFloat((i % 4) * 6), height: 20 + CGFloat((i % 4) * 7))
                            .overlay(
                                Circle()
                                    .stroke(.white.opacity(0.22), lineWidth: 1)
                            )
                            .offset(
                                x: CGFloat((i * 29) % 240) - 120,
                                y: floatPhase ? CGFloat(-150 - ((i * 14) % 120)) : CGFloat(32 + (i % 6) * 18)
                            )
                            .animation(
                                .easeInOut(duration: 1.7 + Double(i) * 0.07).repeatForever(autoreverses: true),
                                value: floatPhase
                            )
                    }
                }
                .frame(height: 170)
                .offset(y: -200)

                VStack(spacing: 12) {
                    BrushRevealText(
                        text: language == .italian ? "Vai cosi!" : "Let's go!",
                        colorA: .orange,
                        colorB: .pink
                    )
                    .padding(.top, 2)

                    Text(language == .italian ? "Livello aumentato!" : "Level Up!")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.orange, Color.pink, Color.red],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    Text(language == .italian ? "Nuovo titolo sbloccato" : "New title unlocked")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)

                    Text(language == .italian ? event.toLevel.titleIT : event.toLevel.titleEN)
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.45))
                        )

                    Text(
                        language == .italian
                        ? "Punteggio totale: \(event.totalScore)"
                        : "Total score: \(event.totalScore)"
                    )
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)

                    Button(action: onDismiss) {
                        AutoAdvanceProgressButtonLabel(
                            title: language == .italian ? "Continua" : "Continue",
                            isActive: isAutoDismissActive,
                            start: autoDismissStart,
                            duration: autoDismissDuration,
                            fixedWidth: 170
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity)
                .frame(height: min(360, geo.size.height * 0.5), alignment: .top)
                .background(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.65),
                            Color.yellow.opacity(0.18),
                            Color.pink.opacity(0.14)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Color.orange.opacity(0.45), lineWidth: 1.4)
                )
                .shadow(color: .orange.opacity(0.22), radius: 18, x: 0, y: -2)
            }
            .onAppear {
                floatPhase = true
                confettiPhase = true
            }
        }
    }

    private func balloonColor(_ idx: Int) -> Color {
        let colors: [Color] = [.red, .blue, .green, .yellow, .orange, .pink]
        return colors[idx % colors.count]
    }
}

private struct BrushRevealText: View {
    let text: String
    let colorA: Color
    let colorB: Color
    @State private var shown = 0
    @State private var bounce = false

    var body: some View {
        Text(String(text.prefix(max(0, shown))))
            .font(.custom("MarkerFelt-Wide", size: 42))
            .foregroundStyle(
                LinearGradient(
                    colors: [colorA, colorB],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .shadow(color: colorB.opacity(0.30), radius: bounce ? 10 : 4)
            .scaleEffect(bounce ? 1.03 : 0.97)
            .onAppear {
                shown = 0
                bounce = false
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    bounce = true
                }
                Task { @MainActor in
                    for i in 1...text.count {
                        shown = i
                        try? await Task.sleep(nanoseconds: 42_000_000)
                    }
                }
            }
    }
}

private struct CuriosityPopupOverlay: View {
    let text: String
    let language: SettingsViewModel.Language
    let isAutoDismissActive: Bool
    let autoDismissStart: Date?
    let autoDismissDuration: Double
    let onMore: () -> Void
    let onLess: () -> Void
    let onBackToArtwork: () -> Void
    let onSkip: () -> Void
    @State private var pulse = false
    @State private var flashMore = false
    @State private var flashLess = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.35))
                        .frame(width: 42, height: 5)
                        .padding(.top, 10)
                        .padding(.bottom, 10)

                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color.orange.opacity(0.65), Color.yellow.opacity(0.6)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 64, height: 64)
                            .scaleEffect(pulse ? 1.07 : 0.96)
                            .shadow(color: .yellow.opacity(pulse ? 0.45 : 0.2), radius: pulse ? 14 : 6)

                        Image(systemName: "sparkles")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .padding(.bottom, 12)

                    Text(L10n.curiosityPopupTitle(language))
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .padding(.bottom, 10)

                    Text(text)
                        .font(.system(size: 20, weight: .medium, design: .rounded))
                        .lineSpacing(3)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 14)

                    CuriositySkipButton(
                        title: L10n.curiosityPopupSkip(language),
                        isActive: isAutoDismissActive,
                        start: autoDismissStart,
                        duration: autoDismissDuration,
                        onTap: onSkip
                    )
                    .padding(.bottom, 8)

                    HStack(spacing: 10) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.14)) { flashMore = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                withAnimation(.easeInOut(duration: 0.12)) { flashMore = false }
                            }
                            onMore()
                        } label: {
                            Text(language == .italian ? "Più curiosità" : "More curiosities")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(flashMore ? Color.green.opacity(0.36) : Color.green.opacity(0.15))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.easeInOut(duration: 0.14)) { flashLess = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                withAnimation(.easeInOut(duration: 0.12)) { flashLess = false }
                            }
                            onLess()
                        } label: {
                            Text(language == .italian ? "Meno curiosità" : "Less curiosities")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(flashLess ? Color.orange.opacity(0.36) : Color.orange.opacity(0.15))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 10)

                    Button(action: onBackToArtwork) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.uturn.backward.circle.fill")
                            Text(language == .italian ? "Torna all'opera" : "Back to artwork")
                        }
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(Color.blue.opacity(0.16))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 4)
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity)
                .frame(height: min(390, geo.size.height * 0.56), alignment: .top)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Color.white.opacity(0.22), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.22), radius: 22, x: 0, y: -2)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                    pulse.toggle()
                }
            }
        }
    }
}

private struct CuriositySkipButton: View {
    let title: String
    let isActive: Bool
    let start: Date?
    let duration: Double
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.blue.opacity(0.18))

                if isActive, let start {
                    TimelineView(.animation) { ctx in
                        let elapsed = ctx.date.timeIntervalSince(start)
                        let progress = max(0, min(1, elapsed / max(0.001, duration)))

                        GeometryReader { geo in
                            Capsule()
                                .fill(Color.blue.opacity(0.42))
                                .frame(width: geo.size.width * progress)
                        }
                    }
                }

                HStack(spacing: 6) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.blue)
                .frame(maxWidth: .infinity)
            }
            .frame(width: 128, height: 38)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.blue.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - HUD

private struct TimeAttackHUD: View {
    let timeRemaining: Int
    let score: Int
    let language: SettingsViewModel.Language

    var body: some View {
        HStack {
            Label("\(timeRemaining)s", systemImage: "timer")
                .font(.system(size: 15, weight: .bold, design: .rounded))

            Spacer()

            Label("\(score)", systemImage: "bolt.fill")
                .font(.system(size: 15, weight: .bold, design: .rounded))
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
