//
//  GameEngine.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import Foundation

final class GameEngine {
    private enum ProQuestionType: CaseIterable {
        case artist
        case style
        case title
    }

    func makeRound(
        from artworks: [ArtworkRecord],
        language: SettingsViewModel.Language,
        mode: QuizMode,
        artwork: ArtworkRecord
    ) -> GameRound? {
        guard artworks.count >= 4 else { return nil }
        return makeRoundSingle(from: artworks, artwork: artwork, language: language, mode: mode)
    }

    func makeRound(
        from artworks: [ArtworkRecord],
        language: SettingsViewModel.Language,
        mode: QuizMode,
        excludingRecentIDs recent: Set<String> = []
    ) -> GameRound? {

        guard artworks.count >= 4 else { return nil }

        // pool anti-repeat (se vuoto, fallback a tutti)
        let filtered = artworks.filter { !recent.contains($0.id) }
        let usable = filtered.isEmpty ? artworks : filtered

        if mode == .timeAttack {
            return makeTimeAttackRound(from: usable, language: language)
        }

        guard let artwork = usable.randomElement() else { return nil }
        return makeRoundSingle(from: usable, artwork: artwork, language: language, mode: mode)
    }

    // MARK: - Time Attack (weighted)

    private func makeTimeAttackRound(
        from artworks: [ArtworkRecord],
        language: SettingsViewModel.Language
    ) -> GameRound? {

        // Proviamo più volte per evitare “Unknown” / label vuote / secolo nil…
        for _ in 0..<24 {
            let pickedMode = pickTimeAttackQuestionTypeWeighted()
            guard let artwork = artworks.randomElement() else { return nil }

            if let r = makeRoundSingle(from: artworks, artwork: artwork, language: language, mode: pickedMode) {
                return r
            }
        }
        return nil
    }

    private func pickTimeAttackQuestionTypeWeighted() -> QuizMode {
        // ✅ preferisci artista; poi pari periodo e stile
        let roll = Int.random(in: 0..<100)
        if roll < 60 { return .artist }
        if roll < 80 { return .period }
        return .style
    }

    // MARK: - Single

    private func makeRoundSingle(
        from artworks: [ArtworkRecord],
        artwork: ArtworkRecord,
        language: SettingsViewModel.Language,
        mode: QuizMode
    ) -> GameRound? {

        switch mode {
        case .artist:
            let correct = artwork.displayArtist

            let pool = artworks
                .map { $0.displayArtist }
                .filter { normalize($0) != normalize(correct) }
                .uniquePreservingOrder()

            let distractors = Array(pool.shuffled().prefix(3))
            guard distractors.count == 3 else { return nil }

            let all = (distractors + [correct]).shuffled()

            return GameRound(
                artwork: artwork,
                prompt: L10n.quizPromptArtist(language),
                choices: all,
                correctAnswer: correct,
                mode: .artist
            )

        case .period:
            guard let correct = artwork.centuryLabel(language: language) else { return nil }

            let pool = artworks
                .compactMap { $0.centuryLabel(language: language) }
                .filter { $0 != correct }
                .uniquePreservingOrder()

            let distractors = Array(pool.shuffled().prefix(3))
            guard distractors.count == 3 else { return nil }

            let all = (distractors + [correct]).shuffled()

            return GameRound(
                artwork: artwork,
                prompt: L10n.quizPromptCentury(language),
                choices: all,
                correctAnswer: correct,
                mode: .period
            )

        case .style:
            let correct = artwork.displayStyle(language: language)
            guard isUsableLabel(correct) else { return nil }

            let pool = artworks
                .map { $0.displayStyle(language: language) }
                .filter { isUsableLabel($0) && normalize($0) != normalize(correct) }
                .uniquePreservingOrder()

            let distractors = Array(pool.shuffled().prefix(3))
            guard distractors.count == 3 else { return nil }

            let all = (distractors + [correct]).shuffled()

            return GameRound(
                artwork: artwork,
                prompt: L10n.quizPromptStyle(language),
                choices: all,
                correctAnswer: correct,
                mode: .style
            )

        case .pro:
            return makeProRound(from: artworks, artwork: artwork, language: language)

        case .timeAttack:
            return nil // gestito da makeTimeAttackRound
        }
    }

    private func makeProRound(
        from artworks: [ArtworkRecord],
        artwork: ArtworkRecord,
        language: SettingsViewModel.Language
    ) -> GameRound? {

        let randomizedTypes = ProQuestionType.allCases.shuffled()
        for questionType in randomizedTypes {
            switch questionType {
            case .artist:
                let correct = artwork.displayArtist

                let pool = artworks
                    .map { $0.displayArtist }
                    .filter { normalize($0) != normalize(correct) }
                    .uniquePreservingOrder()

                let distractors = Array(pool.shuffled().prefix(3))
                guard distractors.count == 3 else { continue }

                return GameRound(
                    artwork: artwork,
                    prompt: L10n.quizPromptProArtist(language),
                    choices: (distractors + [correct]).shuffled(),
                    correctAnswer: correct,
                    mode: .pro
                )

            case .style:
                let correct = artwork.displayStyle(language: language)
                guard isUsableLabel(correct) else { continue }

                let pool = artworks
                    .map { $0.displayStyle(language: language) }
                    .filter { isUsableLabel($0) && normalize($0) != normalize(correct) }
                    .uniquePreservingOrder()

                let distractors = Array(pool.shuffled().prefix(3))
                guard distractors.count == 3 else { continue }

                return GameRound(
                    artwork: artwork,
                    prompt: L10n.quizPromptProStyle(language),
                    choices: (distractors + [correct]).shuffled(),
                    correctAnswer: correct,
                    mode: .pro
                )

            case .title:
                let correct = artwork.displayTitle(language: language)
                guard isUsableLabel(correct) else { continue }

                let pool = artworks
                    .map { $0.displayTitle(language: language) }
                    .filter { isUsableLabel($0) && normalize($0) != normalize(correct) }
                    .uniquePreservingOrder()

                let distractors = Array(pool.shuffled().prefix(3))
                guard distractors.count == 3 else { continue }

                return GameRound(
                    artwork: artwork,
                    prompt: L10n.quizPromptProTitle(language),
                    choices: (distractors + [correct]).shuffled(),
                    correctAnswer: correct,
                    mode: .pro
                )
            }
        }

        return nil
    }

    // MARK: - Helpers

    func isCorrect(selected: String, correct: String) -> Bool {
        normalize(selected) == normalize(correct)
    }

    private func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCanonicalMapping
            .lowercased()
    }

    private func isUsableLabel(_ s: String) -> Bool {
        let t = normalize(s)
        if t.isEmpty { return false }
        if t == "unknown" { return false }
        if t.contains("unknown") { return false }
        if t == "n/a" { return false }
        return true
    }
}

private extension Array where Element == String {
    func uniquePreservingOrder() -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for s in self {
            let k = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !k.isEmpty, !seen.contains(k) {
                seen.insert(k)
                out.append(s)
            }
        }
        return out
    }
}
