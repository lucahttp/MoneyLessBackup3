import Foundation
import GRDB

struct Photo: Codable, FetchableRecord, PersistableRecord, Identifiable {
    var id: String
    var localIdentifier: String?  // PHAsset ID
    var filename: String
    var localPath: String?
    var size: Int
    var hash: String?
    var remoteURL: String?
    var status: PhotoStatus

    enum PhotoStatus: String, Codable {
        case local
        case uploaded
        case freed
    }
}
