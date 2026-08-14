//
//  PhotoLibraryService.swift
//  PhotoCleaner
//
//  Created by Assistant on 2025/9/23.
//

import Foundation
import SwiftUI
import Photos

/// Service responsible for requesting authorization and fetching photo assets
/// grouped by calendar day. All public methods are safe to call from the main actor.
@MainActor
final class PhotoLibraryService: ObservableObject {
    enum AuthorizationState {
        case notDetermined
        case authorized
        case limited
        case denied
    }

    struct DaySection: Identifiable, Hashable {
        let id: String
        let date: Date
        let assets: [PHAsset]
    }

    @Published private(set) var authorizationState: AuthorizationState = .notDetermined

    private let imageManager = PHCachingImageManager()

    func requestAuthorizationIfNeeded() async {
        let current = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch current {
        case .authorized:
            authorizationState = .authorized
        case .limited:
            authorizationState = .limited
        case .denied, .restricted:
            authorizationState = .denied
        case .notDetermined:
            let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            switch status {
            case .authorized:
                authorizationState = .authorized
            case .limited:
                authorizationState = .limited
            case .denied, .restricted:
                authorizationState = .denied
            case .notDetermined:
                authorizationState = .notDetermined
            @unknown default:
                authorizationState = .denied
            }
        @unknown default:
            authorizationState = .denied
        }
    }

    /// Fetch photo assets, grouped by day, newest first.
    func loadPhotoDaySections() async -> [DaySection] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        let fetched = PHAsset.fetchAssets(with: options)

        var sectionsByDay: [String: DaySection] = [:]
        var orderKeys: [String] = []

        fetched.enumerateObjects { asset, _, _ in
            guard let date = asset.creationDate else { return }
            let dayKey = Self.dayKey(from: date)
            if var section = sectionsByDay[dayKey] {
                var assets = section.assets
                assets.append(asset)
                sectionsByDay[dayKey] = DaySection(id: dayKey, date: section.date, assets: assets)
            } else {
                sectionsByDay[dayKey] = DaySection(id: dayKey, date: Self.startOfDay(for: date), assets: [asset])
                orderKeys.append(dayKey)
            }
        }

        // orderKeys were appended in descending date order due to fetch sort
        let sections: [DaySection] = orderKeys.compactMap { key in
            sectionsByDay[key]
        }
        return sections
    }

    // MARK: - Helpers

    private static func startOfDay(for date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }

    private static func dayKey(from date: Date) -> String {
        let start = startOfDay(for: date)
        return ISO8601DateFormatter().string(from: start)
    }
}



