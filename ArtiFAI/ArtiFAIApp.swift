//
//  ArtiFAIApp.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

@main
struct ArtiFAIApp: App {
    @StateObject private var settings = SettingsViewModel()
    @StateObject private var scoreStore = ScoreStore()
    @StateObject private var collection = CollectionStore()
    @StateObject private var dailyStore = DailyChallengeStore()
    @StateObject private var mistakeStore = MistakeStore()
    @StateObject private var curiosityStore = CuriosityStore()
    @StateObject private var dailyMissionsStore = DailyMissionsStore()
    @StateObject private var discoveryStore = DiscoveryStore()

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environmentObject(settings)
                .environmentObject(scoreStore)
                .environmentObject(collection)
                .environmentObject(dailyStore)
                .environmentObject(mistakeStore)
                .environmentObject(curiosityStore)
                .environmentObject(dailyMissionsStore)
                .environmentObject(discoveryStore)
        }
    }
}

private struct AppRootView: View {
    @State private var showIntro = true
    @State private var iconOffset = CGSize(width: -520, height: -880)
    @State private var iconScaleX: CGFloat = 0.80
    @State private var iconScaleY: CGFloat = 0.80
    @State private var iconRotation: Double = -120
    @State private var textOpacity = 0.0
    @State private var textScale: CGFloat = 0.82
    @State private var splashScale: CGFloat = 1.0
    @State private var splashOpacity = 1.0

    var body: some View {
        ZStack {
            MenuView()

            if showIntro {
                IntroSplashView(
                    iconOffset: iconOffset,
                    iconScaleX: iconScaleX,
                    iconScaleY: iconScaleY,
                    iconRotation: iconRotation,
                    textOpacity: textOpacity,
                    textScale: textScale,
                    splashScale: splashScale,
                    splashOpacity: splashOpacity
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .task {
            guard showIntro else { return }

            try? await Task.sleep(nanoseconds: 120_000_000)

            // Orbit-in: the icon follows a curved path, spins, then settles.
            withAnimation(.easeOut(duration: 0.42)) {
                iconOffset = CGSize(width: 120, height: -140)
                iconScaleX = 0.90
                iconScaleY = 0.90
                iconRotation = 120
            }

            try? await Task.sleep(nanoseconds: 300_000_000)

            withAnimation(.easeInOut(duration: 0.30)) {
                iconOffset = CGSize(width: 70, height: 70)
                iconScaleX = 0.96
                iconScaleY = 0.96
                iconRotation = 265
            }

            try? await Task.sleep(nanoseconds: 220_000_000)

            withAnimation(.interpolatingSpring(stiffness: 215, damping: 14)) {
                iconOffset = CGSize(width: -18, height: 12)
                iconScaleX = 1.08
                iconScaleY = 0.94
                iconRotation = 348
            }

            try? await Task.sleep(nanoseconds: 160_000_000)
            withAnimation(.interpolatingSpring(stiffness: 210, damping: 16)) {
                iconOffset = .zero
                iconScaleX = 1.0
                iconScaleY = 1.0
                iconRotation = 360
            }

            try? await Task.sleep(nanoseconds: 650_000_000)

            withAnimation(.interpolatingSpring(stiffness: 180, damping: 16)) {
                textOpacity = 1.0
                textScale = 1.0
            }

            try? await Task.sleep(nanoseconds: 680_000_000)

            // Start zoom after the text dissolve.
            withAnimation(.easeIn(duration: 0.45)) {
                splashScale = 4.2
                splashOpacity = 0
            }

            try? await Task.sleep(nanoseconds: 450_000_000)
            showIntro = false
        }
    }
}

private struct IntroSplashView: View {
    let iconOffset: CGSize
    let iconScaleX: CGFloat
    let iconScaleY: CGFloat
    let iconRotation: Double
    let textOpacity: Double
    let textScale: CGFloat
    let splashScale: CGFloat
    let splashOpacity: Double

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                AppIconImageView()
                    .frame(width: 116, height: 116)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .shadow(color: .black.opacity(0.15), radius: 12, y: 6)
                    .offset(iconOffset)
                    .scaleEffect(x: iconScaleX, y: iconScaleY)
                    .rotationEffect(.degrees(iconRotation))

                Text("ArtiFAI")
                    .font(.system(size: 62, weight: .bold, design: .rounded).italic())
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.orange, Color(red: 1.0, green: 0.55, blue: 0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: Color.orange.opacity(0.30), radius: 10, y: 3)
                    .opacity(textOpacity)
                    .scaleEffect(textScale)
            }
            .scaleEffect(splashScale)
            .opacity(splashOpacity)
        }
    }
}

private struct AppIconImageView: View {
    var body: some View {
#if canImport(UIKit)
        if let image = AppIconProvider.image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            fallbackIcon
        }
#else
        fallbackIcon
#endif
    }

    private var fallbackIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.orange.opacity(0.16))
            Image(systemName: "paintpalette.fill")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(.orange)
        }
    }
}

#if canImport(UIKit)
private enum AppIconProvider {
    static var image: UIImage? {
        if let iconName = currentIconName,
           let image = UIImage(named: iconName) {
            return image
        }
        if let image = UIImage(named: "icon") {
            return image
        }
        return nil
    }

    private static var currentIconName: String? {
        guard
            let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any],
            let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
            let files = primary["CFBundleIconFiles"] as? [String]
        else {
            return nil
        }
        return files.last
    }
}
#endif
