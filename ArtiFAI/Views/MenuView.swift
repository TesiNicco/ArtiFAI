//
//  MenuView.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import SwiftUI

struct MenuView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var dailyStore: DailyChallengeStore

    private let maxContentWidth: CGFloat = 420
    private let sidePadding: CGFloat = 20

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let screenW = geo.size.width
                let contentW = min(maxContentWidth, screenW - (sidePadding * 2))

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 16) {

                        MenuHeaderView()
                            .frame(width: contentW)
                            .padding(.top, 10)

                        VStack(spacing: 14) {
                            NavigationLink {
                                DailyChallengeView()
                            } label: {
                                MenuCard(
                                    icon: "sun.max.fill",
                                    title: settings.language == .italian ? "Sfida del Giorno" : "Daily Challenge",
                                    subtitle: dailyStore.hasCompletedToday
                                        ? (settings.language == .italian ? "Completata, torna domani." : "Completed, come back tomorrow.")
                                        : (settings.language == .italian ? "3 domande fisse, una volta al giorno." : "3 fixed questions, once per day."),
                                    tint: .mint
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                GameViewWrapper(mode: .artist)
                            } label: {
                                MenuCard(
                                    icon: "paintbrush.pointed.fill",
                                    title: L10n.menuCardArtistTitle(settings.language),
                                    subtitle: L10n.menuCardArtistSubtitle(settings.language),
                                    tint: .blue
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                GameViewWrapper(mode: .style)
                            } label: {
                                MenuCard(
                                    icon: "sparkles",
                                    title: L10n.menuCardStyleTitle(settings.language),
                                    subtitle: L10n.menuCardStyleSubtitle(settings.language),
                                    tint: .green
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                GameViewWrapper(mode: .period)
                            } label: {
                                MenuCard(
                                    icon: "clock.fill",
                                    title: L10n.menuCardPeriodTitle(settings.language),
                                    subtitle: L10n.menuCardPeriodSubtitle(settings.language),
                                    tint: .purple
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                GameViewWrapper(mode: .pro)
                            } label: {
                                MenuCard(
                                    icon: "scope",
                                    title: L10n.menuCardProTitle(settings.language),
                                    subtitle: L10n.menuCardProSubtitle(settings.language),
                                    tint: .indigo
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                GameViewWrapper(mode: .timeAttack)
                            } label: {
                                MenuCard(
                                    icon: "timer",
                                    title: settings.language == .italian ? "Sfida a tempo" : "Time Attack",
                                    subtitle: settings.language == .italian
                                        ? "60 secondi, quante ne sai?"
                                        : "60 seconds, how many can you get?",
                                    tint: .red
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                ScoreView()
                            } label: {
                                MenuCard(
                                    icon: "chart.bar.fill",
                                    title: settings.language == .italian ? "Punteggi" : "Scores",
                                    subtitle: settings.language == .italian
                                        ? "Storico delle ultime partite."
                                        : "History of recent games.",
                                    tint: .teal
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                WorksView()
                            } label: {
                                MenuCard(
                                    icon: "square.grid.3x3.fill",
                                    title: settings.language == .italian ? "Opere" : "Works",
                                    subtitle: settings.language == .italian
                                        ? "Collezione e dettagli."
                                        : "Collection and details.",
                                    tint: .pink
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                MedalsView()
                            } label: {
                                MenuCard(
                                    icon: "medal.fill",
                                    title: L10n.menuCardMedalsTitle(settings.language),
                                    subtitle: L10n.menuCardMedalsSubtitle(settings.language),
                                    tint: .yellow
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())

                            NavigationLink {
                                SettingsView()
                            } label: {
                                MenuCard(
                                    icon: "gearshape.fill",
                                    title: L10n.menuCardSettingsTitle(settings.language),
                                    subtitle: L10n.menuCardSettingsSubtitle(settings.language),
                                    tint: .orange
                                )
                                .frame(width: contentW)
                            }
                            .buttonStyle(PressableCardStyle())
                        }

                        Spacer(minLength: 24)
                    }
                    .frame(maxWidth: .infinity)      // centra la colonna
                    .padding(.horizontal, sidePadding)
                    .padding(.bottom, 12)
                }
            }
        }
    }
}

// MARK: - Header

struct MenuHeaderView: View {
    @EnvironmentObject private var settings: SettingsViewModel
    @State private var animate = false

    var body: some View {
        ZStack {
            Image("menu_header")
                .resizable()
                .scaledToFill()
                .frame(height: 240)
                .clipped()

            Color.black.opacity(0.10)

            VStack(spacing: 6) {
                Text(L10n.appTitle(settings.language))
                    .font(.system(size: 34, weight: .bold, design: .rounded))

                Text(L10n.appSubtitle(settings.language))
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.white.opacity(0.58))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(.white.opacity(0.30), lineWidth: 1)
                    )
                    .background(.ultraThinMaterial)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.10), radius: 14, x: 0, y: 10)
            .offset(y: animate ? -2 : 2)
            .opacity(animate ? 1.0 : 0.96)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                    animate = true
                }
            }
        }
        .frame(height: 240)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

// MARK: - Menu Card

private struct MenuCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color

    @State private var shine = false

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(tint.opacity(0.18))
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(tint)
            }
            .frame(width: 54, height: 54)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.ultraThinMaterial)

                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.00),
                                .white.opacity(0.18),
                                .white.opacity(0.00)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .rotationEffect(.degrees(18))
                    .offset(x: shine ? 140 : -140)
                    .opacity(0.55)
                    .blendMode(.plusLighter)
                    .allowsHitTesting(false)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onAppear {
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                shine = true
            }
        }
    }
}
