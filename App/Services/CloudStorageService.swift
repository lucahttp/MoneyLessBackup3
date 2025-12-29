import Foundation

protocol CloudStorageService {
    func upload(data: Data, filename: String, progressHandler: @escaping (Double) -> Void)
        async throws -> URL
    func download(url: URL) async throws -> Data
}

class MockCloudService: CloudStorageService {
    func upload(data: Data, filename: String, progressHandler: @escaping (Double) -> Void)
        async throws -> URL
    {
        // Simulate network delay
        let totalSteps = 10
        for i in 1...totalSteps {
            try await Task.sleep(nanoseconds: 200_000_000)  // 0.2s * 10 = 2s total
            progressHandler(Double(i) / Double(totalSteps))
        }

        // Return a fake URL
        // In a real app, this would be the specific OneDrive/Cloud URL
        return URL(string: "https://mock-cloud-storage.com/\(filename)")!
    }

    func download(url: URL) async throws -> Data {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 1_000_000_000)  // 1s

        // In a mock, we can't really download from the fake URL.
        // For simulation purposes, we might just return empty data or try to read from local file if we had the path.
        // But since we are "freeing space", the local file might be gone.
        // For the sake of this demo, we will return an empty Data buffer or a placeholder image logic should handle "mock" urls.
        // Ideally, the UI handles the placeholder, but if we need bytes, we'll return an empty one.
        return Data()
    }
}
