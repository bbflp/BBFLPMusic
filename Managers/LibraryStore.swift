import Foundation
import SwiftUI

final class LibraryStore: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published var playlists: [Playlist] = []

    init() {
        AppPaths.prepare()
        load()
    }

    func add(_ track: Track) {
        tracks.append(track)
        save()
    }

    func delete(at offsets: IndexSet, from visible: [Track]? = nil) {
        let selected = visible ?? tracks
        let ids = offsets.map { selected[$0].id }
        for id in ids {
            guard let track = tracks.first(where: { $0.id == id }) else { continue }
            try? FileManager.default.removeItem(at: track.fileURL)
            if let cover = track.coverURL { try? FileManager.default.removeItem(at: cover) }
            tracks.removeAll { $0.id == id }
            playlists.indices.forEach { playlists[$0].trackIDs.removeAll { $0 == id } }
        }
        save()
    }

    func updateCover(trackID: UUID, imageData: Data) {
        guard let index = tracks.firstIndex(where: { $0.id == trackID }),
              let image = UIImage(data: imageData),
              let jpeg = image.jpegData(compressionQuality: 0.92) else { return }
        let name = UUID().uuidString + ".jpg"
        do {
            try jpeg.write(to: AppPaths.covers.appendingPathComponent(name))
            tracks[index].coverName = name
            save()
        } catch { print(error) }
    }

    func createPlaylist(_ name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        playlists.append(Playlist(name: clean))
        save()
    }

    func add(_ track: Track, to playlistID: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == playlistID }),
              !playlists[i].trackIDs.contains(track.id) else { return }
        playlists[i].trackIDs.append(track.id)
        save()
    }

    func deletePlaylist(_ id: UUID) {
        playlists.removeAll { $0.id == id }
        save()
    }

    func save() {
        do {
            try JSONEncoder().encode(tracks).write(to: AppPaths.libraryJSON, options: .atomic)
            try JSONEncoder().encode(playlists).write(to: AppPaths.playlistsJSON, options: .atomic)
        } catch { print("Save error: \(error)") }
    }

    private func load() {
        if let data = try? Data(contentsOf: AppPaths.libraryJSON),
           let decoded = try? JSONDecoder().decode([Track].self, from: data) { tracks = decoded }
        if let data = try? Data(contentsOf: AppPaths.playlistsJSON),
           let decoded = try? JSONDecoder().decode([Playlist].self, from: data) { playlists = decoded }
    }

    func reconcileFiles() {
        tracks.removeAll { !FileManager.default.fileExists(atPath: $0.fileURL.path) }
        save()
    }
}
