//
//  DeletionCoordinator.swift
//  PhotoCleaner
//
//  Created by Assistant on 2025/9/23.
//

import Foundation
import Photos

/// Manages delayed deletes with undo window.
@MainActor
final class DeletionCoordinator: ObservableObject {
    struct PendingDelete: Identifiable {
        let id = UUID()
        let asset: PHAsset
        let deadline: Date
        var timer: Timer?
    }

    @Published private(set) var lastPending: PendingDelete?

    func scheduleDelete(asset: PHAsset, delay: TimeInterval = 4.0, commit: @escaping @MainActor () -> Void) {
        let deadline = Date().addingTimeInterval(delay)
        cancelUndo() // only track one pending for simplicity
        var pending = PendingDelete(asset: asset, deadline: deadline, timer: nil)
        let timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                commit()
                self.lastPending = nil
            }
        }
        pending.timer = timer
        lastPending = pending
    }

    func undo() {
        cancelUndo()
    }
    

    private func cancelUndo() {
        lastPending?.timer?.invalidate()
        lastPending = nil
    }
}



