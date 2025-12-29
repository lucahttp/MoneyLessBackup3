import Foundation
import GRDB

struct AppDatabase {
    static let shared = makeShared()

    private static func makeShared() -> DatabaseQueue {
        do {
            let fileManager = FileManager.default
            let folderURL = try fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true)
            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)
            let dbURL = folderURL.appendingPathComponent("db_v2.sqlite")
            databaseURL = dbURL

            let dbQueue = try DatabaseQueue(path: dbURL.path)

            try migrator.migrate(dbQueue)

            return dbQueue
        } catch {
            fatalError("Unresolved error \(error)")
        }
    }

    static var databaseURL: URL?

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1") { db in
            try db.create(table: "photo") { t in
                t.column("id", .text).primaryKey()
                t.column("localIdentifier", .text)
                t.column("filename", .text).notNull()
                t.column("localPath", .text)
                t.column("size", .integer).notNull()
                t.column("hash", .text)
                t.column("remoteURL", .text)
                t.column("status", .text).notNull()
            }
        }

        return migrator
    }
}
