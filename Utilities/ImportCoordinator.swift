import UIKit
import Foundation
import UniformTypeIdentifiers

final class ImportCoordinator {
    static let shared = ImportCoordinator()
    private init() {}

    func importURL(_ url: URL, into store: LibraryStore) {
        let granted = url.startAccessingSecurityScopedResource()
        defer { if granted { url.stopAccessingSecurityScopedResource() } }

        let ext = url.pathExtension.lowercased()
        guard ["mp3", "m4a", "wav", "flac"].contains(ext) else { return }

        AppPaths.prepare()
        let destination = AppPaths.music.appendingPathComponent(UUID().uuidString + "." + ext)
        do {
            try FileManager.default.copyItem(at: url, to: destination)
            MetadataExtractor.read(from: destination) { title, artist, album, duration, artwork in
                var coverName: String?
                if let data = artwork {
                    let name = UUID().uuidString + ".jpg"
                    let target = AppPaths.covers.appendingPathComponent(name)
                    if let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.92) {
                        try? jpeg.write(to: target)
                        coverName = name
                    }
                }
                let track = Track(title: title, artist: artist, album: album,
                                  duration: duration, fileName: destination.lastPathComponent,
                                  coverName: coverName)
                store.add(track)
            }
        } catch {
            print("Import failed: \(error)")
        }
    }
}
