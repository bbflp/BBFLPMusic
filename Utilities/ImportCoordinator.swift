import UIKit
import Foundation

final class ImportCoordinator {
    static let shared = ImportCoordinator()
    private init() {}

    func importURL(_ url: URL, into store: LibraryStore, completion: @escaping (String?) -> Void = { _ in }) {
        DispatchQueue.global(qos: .userInitiated).async {
            let granted = url.startAccessingSecurityScopedResource()
            defer { if granted { url.stopAccessingSecurityScopedResource() } }
            let ext = url.pathExtension.lowercased()
            guard ["mp3", "m4a", "wav", "flac"].contains(ext) else {
                DispatchQueue.main.async { completion("Неподдерживаемый формат: \(ext)") }; return
            }
            AppPaths.prepare()
            let destination = AppPaths.music.appendingPathComponent(UUID().uuidString + "." + ext)
            var coordinationError: NSError?
            var copyError: Error?
            NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readable in
                do { try FileManager.default.copyItem(at: readable, to: destination) }
                catch { copyError = error }
            }
            if let error = copyError ?? coordinationError {
                DispatchQueue.main.async { completion("\(url.lastPathComponent): \(error.localizedDescription)") }; return
            }
            guard FileManager.default.fileExists(atPath: destination.path) else {
                DispatchQueue.main.async { completion("Не удалось скопировать \(url.lastPathComponent)") }; return
            }
            MetadataExtractor.read(from: destination) { title, artist, album, duration, artwork in
                var coverName: String?
                if let data = artwork, let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.92) {
                    let name = UUID().uuidString + ".jpg"
                    do { try jpeg.write(to: AppPaths.covers.appendingPathComponent(name)); coverName = name } catch { print(error) }
                }
                let displayTitle = title == destination.deletingPathExtension().lastPathComponent ? url.deletingPathExtension().lastPathComponent : title
                store.add(Track(title: displayTitle, artist: artist, album: album, duration: duration, fileName: destination.lastPathComponent, coverName: coverName))
                completion(nil)
            }
        }
    }
}
