//
//  PhotoCardStack.swift
//  PhotoCleaner
//
//  Created by Assistant on 2025/9/23.
//

import SwiftUI
import Photos

struct PhotoCardStack: View {
    @EnvironmentObject var appState: AppState
    let cacheManager: ImageCacheManager

    @State private var dragOffset: CGSize = .zero
    @State private var displayedImage: UIImage?

    private func loadCurrentImage(size: CGSize) {
        guard let asset = appState.currentAsset else { displayedImage = nil; return }
        cacheManager.requestImage(for: asset, targetSize: size) { image in
            displayedImage = image
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let image = displayedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .cornerRadius(16)
                        .shadow(radius: 8)
                        .offset(x: dragOffset.width)
                        .gesture(dragGesture(widthThreshold: geo.size.width * 0.25))
                        .onTapGesture { appState.isFullscreen.toggle() }
                        .animation(.spring(), value: dragOffset)
                } else {
                    Color.secondary.opacity(0.1)
                        .cornerRadius(16)
                }
            }
            .onAppear { loadCurrentImage(size: geo.size) }
            .onChange(of: appState.selectedItemIndex) { _ in loadCurrentImage(size: geo.size) }
            .onChange(of: appState.selectedSectionIndex) { _ in loadCurrentImage(size: geo.size) }
        }
    }

    private func dragGesture(widthThreshold: CGFloat) -> some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation
            }
            .onEnded { value in
                let dx = value.translation.width
                if dx < -widthThreshold {
                    dragOffset = CGSize(width: -800, height: 0)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        dragOffset = .zero
                        appState.goNext()
                    }
                } else if dx > widthThreshold {
                    dragOffset = CGSize(width: 800, height: 0)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        dragOffset = .zero
                        appState.softDeleteCurrent()
                    }
                } else {
                    dragOffset = .zero
                }
            }
    }
}



