import Combine
import Foundation
import Photos
import UIKit

class BackupManager: ObservableObject {
    private let repository: PhotoRepository
    private let cloudService: CloudStorageService
    private let photoLibraryService: PhotoLibraryService

    @Published var isBackingUp = false
    @Published var backupProgress: Double = 0.0

    init(
        repository: PhotoRepository, cloudService: CloudStorageService,
        photoLibraryService: PhotoLibraryService
    ) {
        self.repository = repository
        self.cloudService = cloudService
        self.photoLibraryService = photoLibraryService
    }

    func sync() async {
        // Request Auth first
        let authorized = await photoLibraryService.requestAuthorization()
        guard authorized else { return }

        // fetch assets
        let assets = photoLibraryService.fetchAssets()

        // Update DB: Insert new photos if they don't exist
        for asset in assets {
            do {
                // Use localIdentifier as unique ID
                if try await repository.photo(withId: asset.localIdentifier) == nil {
                    // Create Photo entity
                    let resources = PHAssetResource.assetResources(for: asset)
                    let filename = resources.first?.originalFilename ?? "Photo"
                    let size = (resources.first?.value(forKey: "fileSize") as? Int) ?? 0

                    let photo = Photo(
                        id: asset.localIdentifier,
                        localIdentifier: asset.localIdentifier,
                        filename: filename,
                        localPath: nil,  // Managed by PhotoKit
                        size: size,
                        hash: nil,
                        remoteURL: nil,
                        status: .local
                    )
                    try await repository.save(photo)
                }
            } catch {
                print("Error syncing asset \(asset.localIdentifier): \(error)")
            }
        }
    }

    func backupAll() async {
        guard !isBackingUp else { return }
        await MainActor.run {
            self.isBackingUp = true
            self.backupProgress = 0.0
        }

        defer {
            Task { @MainActor in self.isBackingUp = false }
        }

        do {
            let allPhotos = try await repository.fetchAll()
            // Filter photos that need backup (status == .local)
            let photosToBackup = allPhotos.filter { $0.status == .local }

            let total = Double(photosToBackup.count)
            var current = 0.0

            for var photo in photosToBackup {
                guard let localId = photo.localIdentifier else { continue }
                let assets = PHAsset.fetchAssets(withLocalIdentifiers: [localId], options: nil)
                guard let asset = assets.firstObject else { continue }

                // Get Data
                let data = await requestImageData(for: asset)
                guard let validData = data else { continue }

                let remoteURL = try await cloudService.upload(
                    data: validData, filename: photo.filename
                ) { _ in }

                photo.status = .uploaded
                photo.remoteURL = remoteURL.absoluteString
                try await repository.save(photo)

                current += 1
                await MainActor.run {
                    self.backupProgress = current / total
                }
            }
        } catch {
            print("Backup error: \(error)")
        }
    }

    func freeUpSpace() async {
        do {
            let allPhotos = try await repository.fetchAll()
            let photosToFree = allPhotos.filter { $0.status == .uploaded }

            // Delete from Photo Library
            let assetIdsToDelete = photosToFree.compactMap { $0.localIdentifier }
            guard !assetIdsToDelete.isEmpty else { return }

            try await photoLibraryService.deleteAssets(withLocalIdentifiers: assetIdsToDelete)

            // Update DB status to .freed
            for var photo in photosToFree {
                photo.status = .freed
                try await repository.save(photo)
            }

        } catch {
            print("Free space error: \(error)")
        }
    }

    private func requestImageData(for asset: PHAsset) async -> Data? {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.version = .current
        options.deliveryMode = .highQualityFormat

        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) {
                data, _, _, _ in
                continuation.resume(returning: data)
            }
        }
    }
}
