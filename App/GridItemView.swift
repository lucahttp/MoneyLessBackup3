import Photos
import SwiftUI

struct GridItemView: View {
    let size: Double
    let photo: Photo

    var body: some View {
        ZStack(alignment: .topTrailing) {
            // Priority: PHAsset (Real ID) -> Remote URL (Cloud) -> Local Path (Legacy/Fallback)
            if let localId = photo.localIdentifier {
                // PhotoKit Image
                AsyncPHAssetImage(localIdentifier: localId, size: CGSize(width: size, height: size))
                    .frame(width: size, height: size)
                    .clipped()
            } else if let remoteString = photo.remoteURL, let url = URL(string: remoteString) {
                // Cloud Image
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    ZStack {
                        Color.gray.opacity(0.3)
                        Image(systemName: "cloud")
                    }
                }
                .frame(width: size, height: size)
                .clipped()
            } else if let localPath = photo.localPath, let url = URL(string: "file://\(localPath)")
            {
                // Legacy file path
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    ProgressView()
                }
                .frame(width: size, height: size)
                .clipped()
            }

            // Status Icons
            if photo.status == .uploaded {
                Image(systemName: "checkmark.icloud.fill")
                    .foregroundColor(.white)
                    .padding(4)
                    .background(Color.black.opacity(0.5))
                    .clipShape(Circle())
                    .padding(4)
            } else if photo.status == .freed {
                Image(systemName: "icloud.and.arrow.down.fill")
                    .foregroundColor(.white)
                    .padding(4)
                    .background(Color.black.opacity(0.5))
                    .clipShape(Circle())
                    .padding(4)
            }
        }
    }
}

struct AsyncPHAssetImage: View {
    let localIdentifier: String
    let size: CGSize
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.gray.opacity(0.3)
            }
        }
        .onAppear {
            loadImage()
        }
    }

    private func loadImage() {
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = assets.firstObject else { return }

        // Simple async loader
        // In production, use a dedicated image loader with caching/invalidation
        let manager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .opportunistic

        manager.requestImage(
            for: asset, targetSize: size, contentMode: .aspectFill, options: options
        ) { result, _ in
            if let result = result {
                self.image = result
            }
        }
    }
}
