import Photos
import SwiftUI

struct DetailView: View {
    let photo: Photo

    var body: some View {
        GeometryReader { geometry in
            ScrollView([.horizontal, .vertical]) {
                if let localId = photo.localIdentifier {
                    // PhotoKit Image - High Quality
                    AsyncPHAssetImage(
                        localIdentifier: localId,
                        size: CGSize(
                            width: geometry.size.width * 2, height: geometry.size.height * 2)
                    )  // Request larger size for zoom
                    .frame(width: geometry.size.width, height: geometry.size.height)
                } else if let remoteString = photo.remoteURL, let url = URL(string: remoteString) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    } placeholder: {
                        VStack {
                            ProgressView()
                            Text("Downloading from Cloud...")
                        }
                    }
                } else if let localPath = photo.localPath,
                    let url = URL(string: "file://\(localPath)")
                {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    } placeholder: {
                        ProgressView()
                    }
                }
            }
        }
    }
}
