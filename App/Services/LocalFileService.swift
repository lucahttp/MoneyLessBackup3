import Foundation
import UIKit

class LocalFileService {
    func scanForImages() -> [Photo] {
        preloadSamplePhotos()

        guard let documentDirectory = FileManager.default.documentDirectory else { return [] }

        let urls = FileManager.default.getContentsOfDirectory(documentDirectory).filter {
            $0.isImage
        }

        var photos: [Photo] = []
        for url in urls {
            // In a real app, we would calculate hash here.
            // For simplicity, we use filename as ID/Hash if not changed.
            let resourceValues = try? url.resourceValues(forKeys: [.fileSizeKey])
            let size = resourceValues?.fileSize ?? 0

            let photo = Photo(
                id: url.lastPathComponent,  // Using filename as ID for simplicity
                filename: url.lastPathComponent,
                localPath: url.path,
                size: size,
                hash: nil,  // TODO: Implement hashing if needed
                remoteURL: nil,
                status: .local
            )
            photos.append(photo)
        }
        return photos
    }

    func deleteLocalFile(at path: String) throws {
        if FileManager.default.fileExists(atPath: path) {
            try FileManager.default.removeItem(atPath: path)
        }
    }

    private func preloadSamplePhotos() {
        guard let documentDirectory = FileManager.default.documentDirectory else { return }

        let imageExtensions = ["jpg", "jpeg", "png", "heic"]

        for ext in imageExtensions {
            if let urls = Bundle.main.urls(forResourcesWithExtension: ext, subdirectory: nil) {
                for url in urls {
                    let filename = url.lastPathComponent
                    let destinationURL = documentDirectory.appendingPathComponent(filename)

                    if !FileManager.default.fileExists(atPath: destinationURL.path) {
                        try? FileManager.default.copyItem(at: url, to: destinationURL)
                    }
                }
            }
        }
    }
}
