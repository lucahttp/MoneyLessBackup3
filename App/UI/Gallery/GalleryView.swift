import SwiftUI

struct GalleryView: View {
    @ObservedObject var viewModel: GalleryViewModel
    var filter: Photo.PhotoStatus?  // Optional filter

    @State private var gridColumns = Array(repeating: GridItem(.flexible()), count: 3)

    var filteredPhotos: [Photo] {
        if let filter = filter {
            return viewModel.photos.filter {
                $0.status == filter || (filter == .uploaded && $0.status == .freed)
            }
        }
        return viewModel.photos
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, spacing: 2) {
                ForEach(filteredPhotos) { photo in
                    NavigationLink(destination: DetailView(photo: photo)) {
                        GeometryReader { geo in
                            GridItemView(size: geo.size.width, photo: photo)
                        }
                        .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
            .padding(.horizontal, 2)
        }
        .navigationTitle(filter == .uploaded ? "Cloud Photos" : "All Photos")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    if viewModel.isBackingUp {
                        ProgressView(value: viewModel.backupProgress)
                            .frame(width: 50)
                    }

                    Button(action: {
                        Task { await viewModel.sync() }
                    }) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }

                    Button(action: {
                        Task { await viewModel.backupAll() }
                    }) {
                        Label("Backup", systemImage: "icloud.and.arrow.up")
                    }

                    Button(action: {
                        Task { await viewModel.freeUpSpace() }
                    }) {
                        Label("Free Space", systemImage: "trash.slash")
                    }
                }
            }
        }
        .onAppear {
            Task { await viewModel.sync() }
        }
    }
}
