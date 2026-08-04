//
//  MotivationToast.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import SwiftUI

struct MotivationToast: Identifiable, Equatable {
    enum Kind: Equatable {
        case success
        case warning
        case record
        case boss
        case medal
    }

    let id = UUID()
    let text: String
    let kind: Kind
}

struct MotivationToastView: View {
    let toast: MotivationToast

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.system(size: 20, weight: .bold)) // ⬆️ icona più grande

            Text(toast.text)
                .font(.system(size: 17, weight: .bold, design: .rounded)) // ⬆️ testo
                .lineLimit(2)

            Spacer(minLength: 0)
        }
        .foregroundStyle(foregroundColor)
        .padding(.horizontal, 18)   // ⬆️ più largo
        .padding(.vertical, 14)     // ⬆️ più alto
        .background(
            Capsule()
                .fill(backgroundColor.opacity(0.94))
        )
        .shadow(color: .black.opacity(0.25), radius: 12, y: 8) // ⬆️ più “peso”
    }

    private var iconName: String {
        switch toast.kind {
        case .success: return "sparkles"
        case .warning: return "face.smiling"
        case .record:  return "trophy.fill"
        case .boss: return "bolt.fill"
        case .medal: return "medal.fill"
        }
    }

    private var backgroundColor: Color {
        switch toast.kind {
        case .success: return .green
        case .warning: return .orange
        case .record:  return .purple
        case .boss: return .black
        case .medal: return .yellow
        }
    }

    private var foregroundColor: Color {
        switch toast.kind {
        case .medal: return .black
        default: return .white
        }
    }
}
