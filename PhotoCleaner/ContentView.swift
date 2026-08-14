//
//  ContentView.swift
//  PhotoCleaner
//
//  Created by 徐宇 on 2025/8/23.
//

import SwiftUI
import Photos
import UIKit

struct ContentView: View {
    @StateObject private var appState = AppState(
        libraryService: PhotoLibraryService(),
        cacheManager: ImageCacheManager(),
        deletionCoordinator: DeletionCoordinator()
    )

    var body: some View {
        if appState.sections.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                Text("正在載入照片或等待授權…")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                if case .denied = appState.libraryService.authorizationState {
                    Button("前往設定開啟照片權限") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
            }
            .task { await appState.load() }
        } else {
            VStack(spacing: 12) {
                // 簡易日期標頭（之後以日期滑動列取代）
                if appState.sections.indices.contains(appState.selectedSectionIndex) {
                    let date = appState.sections[appState.selectedSectionIndex].date
                    Text(date.formatted(date: .abbreviated, time: .omitted))
                        .font(.headline)
                }
                PhotoCardStack(cacheManager: appState.cacheManager)
                    .environmentObject(appState)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                HStack {
                    Button {
                        appState.softDeleteCurrent()
                    } label: {
                        Label("刪除", systemImage: "trash")
                            .foregroundStyle(.red)
                    }
                    Spacer()
                    Button {
                        appState.goPrevious()
                    } label: { Image(systemName: "chevron.left") }
                    Button {
                        appState.goNext()
                    } label: { Image(systemName: "chevron.right") }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .task { await appState.load() }
        }
    }
}

#Preview {
    ContentView()
}
