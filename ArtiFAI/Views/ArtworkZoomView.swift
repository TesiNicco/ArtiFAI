//
//  ArtworkZoomView.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 04/01/26.
//

import SwiftUI

struct ArtworkZoomView: View {
    let artwork: ArtworkRecord
    @EnvironmentObject private var settings: SettingsViewModel
    @Environment(\.dismiss) private var dismiss

    // MARK: Zoom
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0

    // MARK: Pan (solo quando zoomato)
    @State private var panOffset: CGSize = .zero
    @State private var lastPanOffset: CGSize = .zero

    // MARK: Drag-to-dismiss (solo a 1x)
    @State private var dismissDragOffsetY: CGFloat = 0

    private var canDragToDismiss: Bool { scale <= 1.05 }
    private var canPan: Bool { scale > 1.05 }

    var body: some View {
        ZStack(alignment: .topTrailing) {

            Color.black
                .opacity(backgroundOpacity)
                .ignoresSafeArea()

            // ✅ contenitore pieno schermo + centrato
            ZStack {
                content
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .offset(y: canDragToDismiss ? dismissDragOffsetY : 0)
            .scaleEffect(dragScale)
            // ✅ gesture “intelligente”: pan se zoomato, dismiss se 1x
            .gesture(dragGesture)
            // ✅ pinch sempre disponibile
            .simultaneousGesture(pinchGesture)
            // ✅ double tap
            .simultaneousGesture(doubleTapGesture)
            .animation(.spring(response: 0.25, dampingFraction: 0.88), value: dismissDragOffsetY)

            closeButton
        }
        .statusBarHidden(true)
        .onChange(of: scale) {
            // se torni a ~1x, resetta pan
            if canDragToDismiss {
                panOffset = .zero
                lastPanOffset = .zero
            }
        }
    }

    private var content: some View {
        Group {
            if let uiImage = ImageLoader.loadBundleImage(relativePath: artwork.file) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .offset(panOffset) // ✅ pan applicato qui
                    .padding(16)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "photo")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))

                    Text(L10n.imageNotFound(settings.language))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding()
            }
        }
    }

    private var closeButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .padding(18)
        }
    }

    // MARK: - Gestures

    /// Un solo drag gesture: se zoomato -> PAN; se 1x -> swipe-down dismiss
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .local)
            .onChanged { v in
                if canPan {
                    // ✅ PAN
                    panOffset = CGSize(
                        width: lastPanOffset.width + v.translation.width,
                        height: lastPanOffset.height + v.translation.height
                    )
                } else {
                    // ✅ swipe down to dismiss (solo verso il basso)
                    if v.translation.height > 0 {
                        dismissDragOffsetY = v.translation.height
                    }
                }
            }
            .onEnded { v in
                if canPan {
                    // ✅ PAN: salva stato
                    lastPanOffset = panOffset
                } else {
                    // ✅ dismiss check
                    let shouldDismiss = v.translation.height > 140 || v.predictedEndTranslation.height > 220
                    if shouldDismiss {
                        dismiss()
                    } else {
                        dismissDragOffsetY = 0
                    }
                }
            }
    }

    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let newScale = lastScale * value
                scale = min(max(newScale, 1.0), 4.0)
            }
            .onEnded { _ in
                lastScale = scale
                // snap pulito
                if scale < 1.03 {
                    scale = 1.0
                    lastScale = 1.0
                }
            }
    }

    private var doubleTapGesture: some Gesture {
        TapGesture(count: 2)
            .onEnded {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                    if scale > 1.05 {
                        scale = 1.0
                        lastScale = 1.0
                        panOffset = .zero
                        lastPanOffset = .zero
                    } else {
                        scale = 2.5
                        lastScale = 2.5
                    }
                }
            }
    }

    // MARK: - Visual helpers

    private var backgroundOpacity: Double {
        // schiarisci solo durante swipe-down a 1x
        guard canDragToDismiss else { return 1.0 }
        let h = max(0, dismissDragOffsetY)
        let t = min(1.0, h / 300.0)
        return 1.0 - Double(t) * 0.45
    }

    private var dragScale: CGFloat {
        // shrink solo durante swipe-down a 1x
        guard canDragToDismiss else { return 1.0 }
        let h = max(0, dismissDragOffsetY)
        let t = min(1.0, h / 400.0)
        return 1.0 - t * 0.06
    }
}
