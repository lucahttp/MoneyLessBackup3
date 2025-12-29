import Foundation
import SwiftUI

class CloudServiceProxy: CloudStorageService, ObservableObject {
    @AppStorage("cloudProvider") private var cloudProvider = "Mock"

    let mockService = MockCloudService()
    let oneDriveService = OneDriveService()

    private var currentService: CloudStorageService {
        if cloudProvider == "OneDrive" {
            return oneDriveService
        } else {
            return mockService
        }
    }

    func upload(data: Data, filename: String, progressHandler: @escaping (Double) -> Void)
        async throws -> URL
    {
        return try await currentService.upload(
            data: data, filename: filename, progressHandler: progressHandler)
    }

    func download(url: URL) async throws -> Data {
        return try await currentService.download(url: url)
    }
}
