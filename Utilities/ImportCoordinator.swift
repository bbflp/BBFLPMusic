import UIKit
import Foundation
import CryptoKit
import AVFoundation

final class ImportCoordinator {
    static let shared = ImportCoordinator()
    private init() {}

    func importURL(_ url: URL, into store: LibraryStore, completion: @escaping (String?) -> Void = { _ in }) {
        DispatchQueue.global(qos: .userInitiated).async {
            let granted = url.startAccessingSecurityScopedResource()
            defer { if granted { url.stopAccessingSecurityScopedResource() } }
            let ext = url.pathExtension.lowercased()
            guard ["mp3", "m4a", "wav", "flac", "mp4"].contains(ext) else {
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
            if ext == "mp4" {
                let asset = AVURLAsset(url: destination)
                let valid = !asset.hasProtectedContent && !asset.tracks(withMediaType: .audio).isEmpty && (try? AVAudioPlayer(contentsOf: destination)) != nil
                guard valid else {
                    try? FileManager.default.removeItem(at: destination)
                    DispatchQueue.main.async { completion("MP4: защищённый, повреждённый или неподдерживаемый аудиофайл") }
                    return
                }
            }
            guard let data = try? Data(contentsOf: destination) else {
                try? FileManager.default.removeItem(at: destination)
                DispatchQueue.main.async { completion("Не удалось прочитать \(url.lastPathComponent)") }; return
            }
            let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            if store.containsContent(hash: hash) {
                try? FileManager.default.removeItem(at: destination)
                DispatchQueue.main.async { completion("Уже есть в библиотеке: \(url.lastPathComponent)") }
                return
            }
            MetadataExtractor.read(from: destination) { title, artist, album, duration, artwork in
                var coverName: String?
                if let data = artwork, let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.92) {
                    let name = UUID().uuidString + ".jpg"
                    do { try jpeg.write(to: AppPaths.covers.appendingPathComponent(name)); coverName = name }
                    catch { print(error) }
                }
                let displayTitle = title == destination.deletingPathExtension().lastPathComponent
                    ? url.deletingPathExtension().lastPathComponent : title
                let track = Track(title: displayTitle, artist: artist, album: album,
                                  duration: duration, fileName: destination.lastPathComponent,
                                  coverName: coverName, contentHash: hash)
                DispatchQueue.main.async {
                    if !store.add(track) {
                        try? FileManager.default.removeItem(at: destination)
                        if let coverName { try? FileManager.default.removeItem(at: AppPaths.covers.appendingPathComponent(coverName)) }
                        completion("Уже есть в библиотеке: \(url.lastPathComponent)")
                    } else {
                        completion(nil)
                    }
                }
            }
        }
    }
}
