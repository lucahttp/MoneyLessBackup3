import Foundation

struct DatabaseExportHelper {
    static func prepareDatabaseForExport() -> URL? {
        guard let dbURL = AppDatabase.databaseURL else { return nil }

        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory
        let destinationURL = tempDir.appendingPathComponent("MoneyLessBackup_DB.sqlite")

        do {
            if fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.removeItem(at: destinationURL)
            }
            try fileManager.copyItem(at: dbURL, to: destinationURL)
            return destinationURL
        } catch {
            print("Export error: \(error)")
            return nil
        }
    }
}
