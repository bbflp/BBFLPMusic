import Foundation

enum AppPaths {
    static let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    static let music = documents.appendingPathComponent("Music", isDirectory: true)
    static let covers = documents.appendingPathComponent("Covers", isDirectory: true)
    static let libraryJSON = documents.appendingPathComponent("library.json")
    static let playlistsJSON = documents.appendingPathComponent("playlists.json")
    static let queueJSON = documents.appendingPathComponent("queue.json")

    static func prepare() {
        try? FileManager.default.createDirectory(at: music, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: covers, withIntermediateDirectories: true)
    }
}
