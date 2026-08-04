//
//  ArtworkImageCard.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import SwiftUI

struct ArtworkImageCard: View {
    let artwork: ArtworkRecord
    @EnvironmentObject private var settings: SettingsViewModel
    @EnvironmentObject private var gameVM: GameViewModel
    @State private var showZoom = false
    @State private var loadedImage: UIImage? = nil
    private let imageBoxHeight: CGFloat = 248
    private let metadataBlockHeight: CGFloat = 78

    var body: some View {
        PrimaryCard {
            VStack(spacing: 8) {

                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.ultraThinMaterial)

                    if let uiImage = loadedImage {
                        let displayImage = proDisplayImage(from: uiImage)
                        Image(uiImage: displayImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                            .padding(10)
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Text(L10n.imageNotFound(settings.language))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                    }
                }
                .frame(height: imageBoxHeight)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
                .onTapGesture {
                    if isProMode && !gameVM.isLocked { return }
                    gameVM.cancelAutoAdvance()
                    showZoom = true
                }
                .task(id: artwork.file) {
                    loadedImage = nil
                    loadedImage = await Task.detached(priority: .userInitiated) {
                        ImageLoader.loadBundleImage(relativePath: artwork.file)
                    }.value
                }

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        if isProMode {
                            if gameVM.isLocked {
                                Text(artwork.displayTitle(language: settings.language))
                                    .font(.headline)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .allowsTightening(true)
                                Text(artwork.displayArtist)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            } else {
                                Text(settings.language == .italian ? "Dettaglio Pro" : "Pro Detail")
                                    .font(.headline)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text(settings.language == .italian ? "Indovina da questo ritaglio" : "Guess from this crop")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }

                            if let licLine = artwork.displayLicenseLine {
                                Text(licLine)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        } else {
                            Text(artwork.displayTitle(language: settings.language))
                                .font(.headline)
                                .lineLimit(2)
                                .minimumScaleFactor(0.6)
                                .allowsTightening(true)

                            VStack(alignment: .leading, spacing: 3) {

                                if gameVM.round?.mode == .style {
                                    Text(artwork.displayPeriod)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                    Text(artwork.displayArtist)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)

                                } else if gameVM.round?.mode == .period {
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

                                if let licLine = artwork.displayLicenseLine {
                                    Text(licLine)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .frame(height: metadataBlockHeight, alignment: .topLeading)
                    .clipped()

                    Spacer()
                    scoreStreakHUD
                }
            }
        }
        .fullScreenCover(isPresented: $showZoom) {
            ArtworkZoomView(artwork: artwork)
                .environmentObject(settings)
        }
    }

    private var isProMode: Bool {
        gameVM.round?.mode == .pro
    }

    private func proDisplayImage(from image: UIImage) -> UIImage {
        guard isProMode else { return image }
        return image.croppedToArtworkDetail(artworkID: artwork.id) ?? image
    }

    @State private var glowOn = false

    private var scoreStreakHUD: some View {
        HStack(spacing: 10) {

            // ⭐ Score in blu
            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .foregroundStyle(.blue)
                Text("\(gameVM.score)")
                    .foregroundStyle(.blue)
            }

            // 🔥 Streak in rosso con glow quando sale
            HStack(spacing: 4) {
                Image(systemName: gameVM.streak >= 2 ? "flame.fill" : "flame")
                    .foregroundStyle(.red)
                    .shadow(color: .red.opacity(glowOn ? 0.75 : 0.0),
                            radius: glowOn ? 10 : 0,
                            x: 0, y: 0)

                Text("\(gameVM.streak)")
                    .foregroundStyle(.red)
                    .shadow(color: .red.opacity(glowOn ? 0.55 : 0.0),
                            radius: glowOn ? 10 : 0,
                            x: 0, y: 0)
            }
        }
        .font(.system(size: 13, weight: .bold, design: .rounded))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .onChange(of: gameVM.streakGlowNonce) {
            glowOn = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation(.easeOut(duration: 0.25)) {
                    glowOn = false
                }
            }
        }
    }
}

private extension UIImage {
    func croppedToArtworkDetail(artworkID: String) -> UIImage? {
        guard let cgImage else { return nil }
        let rect = proDetailRect(for: artworkID)
        let pixelRect = CGRect(
            x: CGFloat(cgImage.width) * rect.origin.x,
            y: CGFloat(cgImage.height) * rect.origin.y,
            width: CGFloat(cgImage.width) * rect.width,
            height: CGFloat(cgImage.height) * rect.height
        ).integral

        guard let cropped = cgImage.cropping(to: pixelRect) else { return nil }
        return UIImage(cgImage: cropped, scale: scale, orientation: imageOrientation)
    }

    func proDetailRect(for artworkID: String) -> CGRect {
        let presets: [CGRect] = [
            CGRect(x: 0.16, y: 0.10, width: 0.40, height: 0.40),
            CGRect(x: 0.44, y: 0.10, width: 0.40, height: 0.40),
            CGRect(x: 0.18, y: 0.30, width: 0.42, height: 0.42),
            CGRect(x: 0.42, y: 0.30, width: 0.42, height: 0.42),
            CGRect(x: 0.28, y: 0.18, width: 0.44, height: 0.44),
            CGRect(x: 0.30, y: 0.40, width: 0.38, height: 0.38)
        ]
        return presets[abs(stableHash(artworkID)) % presets.count]
    }

    func stableHash(_ text: String) -> Int {
        var h = 5381
        for b in text.utf8 {
            h = ((h << 5) &+ h) &+ Int(b)
        }
        return h
    }
}
