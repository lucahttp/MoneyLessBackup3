/*
See the License.txt file for this sample’s licensing information.
*/

import SwiftUI

@main
struct ImageGalleryApp: App {
    // Dependency Injection
    static let repository = GRDBPhotoRepository()
    static let cloudService = CloudServiceProxy()
    static let photoLibraryService = PhotoLibraryService()
    static let localFileService = LocalFileService()  // Kept for legacy/cleanup if needed, or remove? Keeping for ABI
    static let backupManager = BackupManager(
        repository: repository, cloudService: cloudService, photoLibraryService: photoLibraryService
    )

    var body: some Scene {
        WindowGroup {
            FolderListView(repository: Self.repository, backupManager: Self.backupManager)
        }
    }
}
