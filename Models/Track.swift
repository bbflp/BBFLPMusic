import Foundation

struct Track: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var fileName: String
    var coverName: String?
    var dateAdded: Date = Date()

    var fileURL: URL { AppPaths.music.appendingPathComponent(fileName) }
    var coverURL: URL? {
        guard let coverName = coverName else { return nil }
        return AppPaths.covers.appendingPathComponent(coverName)
    }
}

enum RepeatMode: String, Codable, CaseIterable {
    case off, all, one
}
