import SwiftUI
import Combine

struct FolderListView: View {
    @StateObject private var viewModel: FolderListViewModel
    @State private var exportURL: URL?
    @State private var showSettings = false

    // Dependencies to pass down
    let repository: PhotoRepository
    let backupManager: BackupManager

    init(repository: PhotoRepository, backupManager: BackupManager) {
        self.repository = repository
        self.backupManager = backupManager
        _viewModel = StateObject(
            wrappedValue: FolderListViewModel(repository: repository, backupManager: backupManager))
    }

    var body: some View {
        NavigationView {
            List {
                NavigationLink(
                    destination: GalleryView(
                        viewModel: GalleryViewModel(
                            repository: repository, backupManager: backupManager))
                ) {
                    HStack {
                        Image(systemName: "photo.on.rectangle")
                        Text("All Photos")
                        Spacer()
                        Text("\(viewModel.photoCount)")
                            .foregroundColor(.secondary)
                    }
                }

                Section(header: Text("Cloud")) {
                    NavigationLink(
                        destination: GalleryView(
                            viewModel: GalleryViewModel(
                                repository: repository, backupManager: backupManager),
                            filter: .uploaded)
                    ) {
                        HStack {
                            Image(systemName: "icloud")
                            Text("Backed Up")
                            Spacer()
                            Text("\(viewModel.uploadedCount)")
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Folders")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gear")
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    if let dbURL = exportURL {
                        ShareLink(item: dbURL) {
                            Label("Share DB", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        Button(action: {
                            exportURL = DatabaseExportHelper.prepareDatabaseForExport()
                        }) {
                            Label("Prepare Share", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .onAppear {
                viewModel.refreshCounts()
                // Auto prepare for smoother UX or wait for user?
                // Let's do it on appear to have it ready
                exportURL = DatabaseExportHelper.prepareDatabaseForExport()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

@MainActor
class FolderListViewModel: ObservableObject {
    @Published var photoCount: Int = 0
    @Published var uploadedCount: Int = 0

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
                    print("Error observing folder counts: \(error)")
                }
            } receiveValue: { [weak self] photos in
                self?.photoCount = photos.count
                self?.uploadedCount =
                    photos.filter { $0.status == .uploaded || $0.status == .freed }.count
            }
            .store(in: &cancellables)
    }

    func refreshCounts() {
        Task {
            // Just trigger sync to ensure we have latest data
            await backupManager.sync()
        }
    }
}
