//
//  ImageCacheManager.swift
//  PhotoCleaner
//
//  Created by Assistant on 2025/9/23.
//  test

import Foundation
import Photos
import UIKit

/// Thin wrapper around PHCachingImageManager for preloading and fetching images.
final class ImageCacheManager {
    private let cachingManager: PHCachingImageManager

    init(manager: PHCachingImageManager = PHCachingImageManager()) {
        self.cachingManager = manager
    }

    func startCaching(for assets: [PHAsset], targetSize: CGSize, contentMode: PHImageContentMode = .aspectFill) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.isSynchronous = false
        options.isNetworkAccessAllowed = true
        cachingManager.startCachingImages(for: assets, targetSize: targetSize, contentMode: contentMode, options: options)
    }

    func stopCaching(for assets: [PHAsset], targetSize: CGSize, contentMode: PHImageContentMode = .aspectFill) {
        let options = PHImageRequestOptions()
        cachingManager.stopCachingImages(for: assets, targetSize: targetSize, contentMode: contentMode, options: options)
    }

    func requestImage(for asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode = .aspectFill, options: PHImageRequestOptions? = nil, resultHandler: @escaping (UIImage?) -> Void) -> PHImageRequestID {
        let opts = options ?? {
            let o = PHImageRequestOptions()
            o.deliveryMode = .opportunistic
            o.isSynchronous = false
            o.isNetworkAccessAllowed = true
            return o
        }()
        return cachingManager.requestImage(for: asset, targetSize: targetSize, contentMode: contentMode, options: opts) { image, _ in
            resultHandler(image)
        }
    }
}



