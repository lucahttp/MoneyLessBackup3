import Combine
import Foundation
import GRDB

protocol PhotoRepository {
    func observePhotos() -> AnyPublisher<[Photo], Error>
    func save(_ photo: Photo) async throws
    func save(_ photos: [Photo]) async throws
    func delete(_ photo: Photo) async throws
    func fetchAll() async throws -> [Photo]
    func photo(withId id: String) async throws -> Photo?
}

class GRDBPhotoRepository: PhotoRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = AppDatabase.shared) {
        self.dbQueue = dbQueue
    }

    func observePhotos() -> AnyPublisher<[Photo], Error> {
        let observation = ValueObservation.tracking { db in
            try Photo.fetchAll(db)
        }

        return observation.publisher(in: dbQueue)
            .eraseToAnyPublisher()
    }

    func save(_ photo: Photo) async throws {
        try await dbQueue.write { db in
            try photo.save(db)
        }
    }

    func save(_ photos: [Photo]) async throws {
        try await dbQueue.write { db in
            for photo in photos {
                try photo.save(db)
            }
        }
    }

    func delete(_ photo: Photo) async throws {
        try await dbQueue.write { db in
            _ = try photo.delete(db)
        }
    }

    func fetchAll() async throws -> [Photo] {
        try await dbQueue.read { db in
            try Photo.fetchAll(db)
        }
    }

    func photo(withId id: String) async throws -> Photo? {
        try await dbQueue.read { db in
            try Photo.fetchOne(db, key: id)
        }
    }
}
