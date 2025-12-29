import Foundation
import Photos
import UIKit

class PhotoLibraryService: ObservableObject {
    @Published var assets: [PHAsset] = []

    func requestAuthorization() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return status == .authorized || status == .limited
    }

    func fetchAssets() -> [PHAsset] {
        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

        // Fetch all photos
        let fetchResult = PHAsset.fetchAssets(with: .image, options: fetchOptions)

        var fetchedAssets: [PHAsset] = []
        fetchResult.enumerateObjects { asset, _, _ in
            fetchedAssets.append(asset)
        }

        DispatchQueue.main.async {
            self.assets = fetchedAssets
        }

        return fetchedAssets
    }

    func deleteAssets(withLocalIdentifiers identifiers: [String]) async throws {
        let assetsToDelete = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)

        return try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.deleteAssets(assetsToDelete)
        }
    }

    func image(
        for asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode = .aspectFill
    ) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = false  // We are wrapping in async

        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset, targetSize: targetSize, contentMode: contentMode, options: options
            ) { image, info in
                // Check if this is the final high quality image
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if let image = image, !isDegraded {
                    continuation.resume(returning: image)
                } else if image == nil {
                    // Could check for error
                    continuation.resume(returning: nil)
                }
                // Note: requestImage can call completion block multiple times.
                // Using continuation here might be tricky if it calls back multiple times.
                // For valid async wrapping, we should handle deliveryMode .highQualityFormat
                // or handle the first non-degraded image.
            }
        }
    }
}
