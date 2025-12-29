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

    func setupObservation() {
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

        backupManager.$isBackingUp
            .receive(on: DispatchQueue.main)
            .assign(to: \.isBackingUp, on: self)
            .store(in: &cancellables)

        backupManager.$backupProgress
            .receive(on: DispatchQueue.main)
            .assign(to: \.backupProgress, on: self)
            .store(in: &cancellables)
    }

    @Published var isBackingUp = false
    @Published var backupProgress = 0.0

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
