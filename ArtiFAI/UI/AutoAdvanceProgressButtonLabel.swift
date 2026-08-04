//
//  AutoAdvanceProgressButtonLabel.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 05/01/26.
//

import SwiftUI

struct AutoAdvanceProgressButtonLabel: View {
    let title: String
    let isActive: Bool
    let start: Date?
    let duration: Double
    var fixedWidth: CGFloat? = nil
    var fixedHeight: CGFloat = 38

    var body: some View {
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

            HStack(spacing: 8) {
                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(.blue)
            .frame(maxWidth: .infinity)
        }
        .frame(width: fixedWidth)
        .frame(maxWidth: fixedWidth == nil ? .infinity : nil)
        .frame(height: fixedHeight)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.blue.opacity(0.25), lineWidth: 1)
        )
        .contentShape(Capsule())
    }
}
