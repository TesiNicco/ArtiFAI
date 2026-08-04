//
//  QuizCard.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import SwiftUI

struct MultipleChoiceCard: View {
    let prompt: String
    let choices: [String]
    let phase: GamePhase

    let correctAnswer: String
    let wrongChoiceToShow: String?
    let showCorrectAnswer: Bool
    let isLocked: Bool

    let onTapChoice: (String) -> Void

    var body: some View {
        PrimaryCard {
            VStack(alignment: .leading, spacing: 12) {   // ✅ un filo più compatto
                Text(prompt)
                    .font(.system(size: 18, weight: .bold, design: .rounded))

                VStack(spacing: 6) { // ✅ meno spazio tra opzioni
                    ForEach(choices, id: \.self) { c in
                        ChoiceRow(
                            title: c,
                            style: style(for: c),
                            isLocked: isLocked,
                            onTap: { onTapChoice(c) }
                        )
                    }
                }
            }
        }
    }

    private func style(for choice: String) -> ChoiceRowStyle {
        if let wrong = wrongChoiceToShow, eq(choice, wrong) {
            return .wrongSelected
        }
        if showCorrectAnswer, eq(choice, correctAnswer) {
            return .correct
        }
        return .neutral
    }

    private func eq(_ a: String, _ b: String) -> Bool {
        normalize(a) == normalize(b)
    }

    private func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCanonicalMapping
            .lowercased()
    }
}

enum ChoiceRowStyle {
    case neutral
    case correct
    case wrongSelected

    var icon: String {
        switch self {
        case .neutral: return "circle"
        case .correct: return "checkmark.circle.fill"
        case .wrongSelected: return "xmark.circle.fill"
        }
    }

    /// ✅ testo/icona più leggibili su sfondi pieni
    var foreground: Color {
        switch self {
        case .neutral: return .primary
        case .correct: return .black       // ✅ richiesta #1
        case .wrongSelected: return .white
        }
    }

    var background: Color {
        switch self {
        case .neutral: return Color(.secondarySystemBackground)
        case .correct: return Color.green  // verde pieno
        case .wrongSelected: return Color.red
        }
    }
}

private struct ChoiceRow: View {
    let title: String
    let style: ChoiceRowStyle
    let isLocked: Bool
    let onTap: () -> Void
    private let rowHeight: CGFloat = 54

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: style.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(style.foreground)

                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded)) // ✅ un pelo più compatto
                    .foregroundStyle(style.foreground)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer()
            }
            .padding(.vertical, 10)    // ✅ meno alto
            .padding(.horizontal, 12)
            .frame(height: rowHeight)
            .background(style.background)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isLocked)
    }
}
