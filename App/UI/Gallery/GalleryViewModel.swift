import Combine
import Foundation

@MainActor
class GalleryViewModel: ObservableObject {
    @Published var photos: [Photo] = []

    private let repository: PhotoRepository
    private let backupManager: BackupManager
    private var cancellables = Set<AnyCancellable>()

    init(repository: PhotoRepository, backupManager: BackupManager) {
        self.repository = repository
        self.backupManager = backupManager

        setupObservation()
    }

    private func setupObservation() {
        repository.observePhotos()
            .receive(on: DispatchQueue.main)
            .sink { completion in
                if case .failure(let error) = completion {
                    print("Error observing photos: \(error)")
                }
            } receiveValue: { [weak self] photos in
                self?.photos = photos
            }
            .store(in: &cancellables)
    }

    func sync() async {
        await backupManager.sync()
    }

    func backupAll() async {
        await backupManager.backupAll()
    }

    func freeUpSpace() async {
        await backupManager.freeUpSpace()
    }
}
