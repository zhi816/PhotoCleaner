//
//  AppState.swift
//  PhotoCleaner
//
//  Created by Assistant on 2025/9/23.
//

import Foundation
import SwiftUI
import Photos

@MainActor
final class AppState: ObservableObject {
    @Published var sections: [PhotoLibraryService.DaySection] = []
    @Published var selectedSectionIndex: Int = 0
    @Published var selectedItemIndex: Int = 0
    @Published var isFullscreen: Bool = false

    let libraryService: PhotoLibraryService
    let cacheManager: ImageCacheManager
    let deletionCoordinator: DeletionCoordinator

    init(libraryService: PhotoLibraryService, cacheManager: ImageCacheManager, deletionCoordinator: DeletionCoordinator) {
        self.libraryService = libraryService
        self.cacheManager = cacheManager
        self.deletionCoordinator = deletionCoordinator
    }

    var currentAsset: PHAsset? {
        guard sections.indices.contains(selectedSectionIndex) else { return nil }
        let assets = sections[selectedSectionIndex].assets
        guard assets.indices.contains(selectedItemIndex) else { return nil }
        return assets[selectedItemIndex]
    }

    func load() async {
        await libraryService.requestAuthorizationIfNeeded()
        let sections = await libraryService.loadPhotoDaySections()
        self.sections = sections
        selectedSectionIndex = 0
        selectedItemIndex = 0
    }

    func goNext() {
        guard sections.indices.contains(selectedSectionIndex) else { return }
        let assets = sections[selectedSectionIndex].assets
        if selectedItemIndex + 1 < assets.count {
            selectedItemIndex += 1
            return
        }
        // move to next day if exists
        if selectedSectionIndex + 1 < sections.count {
            selectedSectionIndex += 1
            selectedItemIndex = 0
        }
    }

    func goPrevious() {
        guard sections.indices.contains(selectedSectionIndex) else { return }
        if selectedItemIndex > 0 {
            selectedItemIndex -= 1
            return
        }
        if selectedSectionIndex > 0 {
            selectedSectionIndex -= 1
            selectedItemIndex = max(0, sections[selectedSectionIndex].assets.count - 1)
        }
    }

    func softDeleteCurrent(withUndoWindow seconds: TimeInterval = 4.0) {
        guard let asset = currentAsset else { return }
        // Remove from UI immediately
        removeCurrentFromUI()
        // Schedule actual delete commit
        deletionCoordinator.scheduleDelete(asset: asset, delay: seconds) { [weak self] in
            guard let self else { return }
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.deleteAssets([asset] as NSArray)
            }) { _, _ in }
        }
    }

    func undoLastDelete() {
        deletionCoordinator.undo()
        // Put the last removed back to current position is app-level; for simplicity we won't track exact index history here.
        // In a refined version, we would store the removal context and restore precisely.
    }

    private func removeCurrentFromUI() {
        guard sections.indices.contains(selectedSectionIndex) else { return }
        var section = sections[selectedSectionIndex]
        guard section.assets.indices.contains(selectedItemIndex) else { return }

        var newAssets = section.assets
        newAssets.remove(at: selectedItemIndex)
        if newAssets.isEmpty {
            sections.remove(at: selectedSectionIndex)
            selectedSectionIndex = min(selectedSectionIndex, max(0, sections.count - 1))
            selectedItemIndex = 0
        } else {
            sections[selectedSectionIndex] = .init(id: section.id, date: section.date, assets: newAssets)
            selectedItemIndex = min(selectedItemIndex, max(0, newAssets.count - 1))
        }
    }
}



