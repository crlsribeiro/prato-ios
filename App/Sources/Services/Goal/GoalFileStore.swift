import Core
import Foundation

/// What failed with the answers file. Never what was in it (RN35).
enum GoalFileError: Error, Equatable {
    /// It exists but cannot be read: locked iPhone, damaged file or a newer version.
    case unreadable
    case notSaved
    /// The old answers are still there.
    case notErased
}

/// The operations of the disk, replaceable to test each failure.
@MainActor
struct GoalDisk {
    /// The file is the old one or the new one, never half of each, and is unreadable with the iPhone locked.
    static let writingOptions: Data.WritingOptions = [.atomic, .completeFileProtection]

    var excludeFromBackup: (URL) throws -> Void
    var write: (Data, URL) throws -> Void
    var remove: (URL) throws -> Void

    static let live = Self(
        excludeFromBackup: { url in
            var url = url
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try url.setResourceValues(values)
        },
        write: { data, url in try data.write(to: url, options: writingOptions) },
        remove: { url in try FileManager.default.removeItem(at: url) }
    )
}

/// The answers in one small JSON file, outside the backup and iCloud (G2).
@MainActor
struct GoalFileStore: GoalStoring {
    static var defaultFolder: URL {
        URL.applicationSupportDirectory.appending(path: "Goal", directoryHint: .isDirectory)
    }

    private let folder: URL
    private let file: URL
    private let disk: GoalDisk

    init(folder: URL = Self.defaultFolder, disk: GoalDisk = .live) {
        self.folder = folder
        file = folder.appending(path: "goal.json", directoryHint: .notDirectory)
        self.disk = disk
    }

    /// Only a file that does not exist counts as "nothing decided yet".
    func load() throws -> GoalRecord? {
        do {
            return try JSONDecoder().decode(GoalRecord.self, from: Data(contentsOf: file))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        } catch {
            throw GoalFileError.unreadable
        }
    }

    /// The folder leaves the backup before the first answer is written: without that, nothing is saved.
    func save(_ record: GoalRecord) throws {
        do {
            let data = try JSONEncoder().encode(record)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try disk.excludeFromBackup(folder)
            try disk.write(data, file)
        } catch {
            throw GoalFileError.notSaved
        }
        // An atomic write replaces the file, and its mark with it. If this fails, the folder still protects it.
        try? disk.excludeFromBackup(file)
    }

    /// Writes "decided, without answers" over the file. Without room for that, removes it.
    func erase() throws {
        do {
            try save(.erased)
        } catch {
            try remove()
        }
    }

    /// Leaves nothing, not even "decided". A file that does not exist is not a failure.
    func remove() throws {
        do {
            try disk.remove(file)
        } catch CocoaError.fileNoSuchFile {
            return
        } catch {
            throw GoalFileError.notErased
        }
    }
}
