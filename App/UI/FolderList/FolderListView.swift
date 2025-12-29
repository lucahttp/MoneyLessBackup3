import SwiftUI

struct FolderListView: View {
    @StateObject private var viewModel: FolderListViewModel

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
                ToolbarItem(placement: .navigationBarTrailing) {
                    if let dbURL = AppDatabase.databaseURL {
                        ShareLink(item: dbURL) {
                            Label("Share DB", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .onAppear {
                viewModel.refreshCounts()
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
    private let backupManager: BackupManager  // Just to trigger sync maybe?

    init(repository: PhotoRepository, backupManager: BackupManager) {
        self.repository = repository
        self.backupManager = backupManager
    }

    func refreshCounts() {
        Task {
            // Trigger a sync first?
            await backupManager.sync()

            do {
                let photos = try await repository.fetchAll()
                self.photoCount = photos.count
                self.uploadedCount =
                    photos.filter { $0.status == .uploaded || $0.status == .freed }.count
            } catch {
                print("Error fetching counts: \(error)")
            }
        }
    }
}
