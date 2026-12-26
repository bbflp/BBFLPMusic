import Foundation
import SwiftUI
import CryptoKit

final class LibraryStore: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published var playlists: [Playlist] = []
    @Published private(set) var queueTrackIDs: [UUID] = []

    init() {
        AppPaths.prepare()
        load()
    }

    @discardableResult
    func add(_ track: Track) -> Bool {
        if let hash = track.contentHash, tracks.contains(where: { $0.contentHash == hash }) { return false }
        tracks.append(track)
        save()
        return true
    }

    func containsContent(hash: String) -> Bool {
        tracks.contains { track in
            if let storedHash = track.contentHash { return storedHash == hash }
            guard let data = try? Data(contentsOf: track.fileURL) else { return false }
            return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == hash
        }
    }

    func delete(at offsets: IndexSet, from visible: [Track]? = nil) {
        let selected = visible ?? tracks
        let ids = offsets.compactMap { selected.indices.contains($0) ? selected[$0].id : nil }
        deleteTracks(ids)
    }

    func deleteTracks(_ ids: [UUID]) {
        guard !ids.isEmpty else { return }
        for id in ids {
            guard let track = tracks.first(where: { $0.id == id }) else { continue }
            try? FileManager.default.removeItem(at: track.fileURL)
            if let cover = track.coverURL { try? FileManager.default.removeItem(at: cover) }
            tracks.removeAll { $0.id == id }
            playlists.indices.forEach { playlists[$0].trackIDs.removeAll { $0 == id } }
        }
        queueTrackIDs.removeAll { ids.contains($0) }
        save()
    }

    func updateCover(trackID: UUID, imageData: Data) {
        guard let index = tracks.firstIndex(where: { $0.id == trackID }),
              let image = UIImage(data: imageData),
              let jpeg = image.jpegData(compressionQuality: 0.92) else { return }
        let name = UUID().uuidString + ".jpg"
        do {
            try jpeg.write(to: AppPaths.covers.appendingPathComponent(name))
            if let old = tracks[index].coverURL { try? FileManager.default.removeItem(at: old) }
            tracks[index].coverName = name
            save()
        } catch { print(error) }
    }

    func editTrack(_ draft: Track, removeCover: Bool) {
        guard let i = tracks.firstIndex(where: { $0.id == draft.id }) else { return }
        tracks[i].title = draft.title
        tracks[i].artist = draft.artist
        tracks[i].album = draft.album
        tracks[i].genre = draft.genre
        tracks[i].year = draft.year
        if removeCover {
            if let url = tracks[i].coverURL { try? FileManager.default.removeItem(at: url) }
            tracks[i].coverName = nil
        }
        save()
    }

    func toggleFavorite(_ track: Track) {
        guard let i = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        tracks[i].isFavorite = !tracks[i].favorite
        save()
    }

    func createPlaylist(_ name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        playlists.append(Playlist(name: clean))
        save()
    }

    func renamePlaylist(_ id: UUID, to name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let i = playlists.firstIndex(where: { $0.id == id }) else { return }
        playlists[i].name = clean
        save()
    }

    func add(_ track: Track, to playlistID: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == playlistID }),
              !playlists[i].trackIDs.contains(track.id) else { return }
        playlists[i].trackIDs.append(track.id)
        save()
    }

    func add(_ tracks: [Track], to playlistID: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        var existing = Set(playlists[i].trackIDs)
        let additions = tracks.map(\.id).filter { existing.insert($0).inserted }
        playlists[i].trackIDs.append(contentsOf: additions)
        save()
    }

    func remove(_ track: Track, from playlistID: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        playlists[i].trackIDs.removeAll { $0 == track.id }
        save()
    }

    func movePlaylistTracks(playlistID: UUID, from source: IndexSet, to destination: Int) {
        guard let i = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        playlists[i].trackIDs.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func deletePlaylist(_ id: UUID) {
        playlists.removeAll { $0.id == id }
        save()
    }

    func setQueue(_ tracks: [Track]) {
        queueTrackIDs = tracks.map(\.id)
        saveQueue()
    }

    func enqueue(_ track: Track) {
        guard !queueTrackIDs.contains(track.id) else { return }
        queueTrackIDs.append(track.id)
        saveQueue()
    }

    func insertNext(_ track: Track, after currentID: UUID?) {
        queueTrackIDs.removeAll { $0 == track.id }
        if let currentID, let index = queueTrackIDs.firstIndex(of: currentID) {
            queueTrackIDs.insert(track.id, at: index + 1)
        } else {
            queueTrackIDs.insert(track.id, at: 0)
        }
        saveQueue()
    }

    func removeFromQueue(_ track: Track) {
        queueTrackIDs.removeAll { $0 == track.id }
        saveQueue()
    }

    func moveQueue(from source: IndexSet, to destination: Int) {
        queueTrackIDs.move(fromOffsets: source, toOffset: destination)
        saveQueue()
    }

    var queuedTracks: [Track] {
        queueTrackIDs.compactMap { id in tracks.first { $0.id == id } }
    }

    func save() {
        do {
            try JSONEncoder().encode(tracks).write(to: AppPaths.libraryJSON, options: .atomic)
            try JSONEncoder().encode(playlists).write(to: AppPaths.playlistsJSON, options: .atomic)
            saveQueue()
        } catch { print("Save error: \(error)") }
    }

    private func saveQueue() {
        do { try JSONEncoder().encode(queueTrackIDs).write(to: AppPaths.queueJSON, options: .atomic) }
        catch { print("Queue save error: \(error)") }
    }

    private func load() {
        if let data = try? Data(contentsOf: AppPaths.libraryJSON),
           let decoded = try? JSONDecoder().decode([Track].self, from: data) { tracks = decoded }
        if let data = try? Data(contentsOf: AppPaths.playlistsJSON),
           let decoded = try? JSONDecoder().decode([Playlist].self, from: data) { playlists = decoded }
        if let data = try? Data(contentsOf: AppPaths.queueJSON),
           let decoded = try? JSONDecoder().decode([UUID].self, from: data) { queueTrackIDs = decoded }
        queueTrackIDs.removeAll { id in !tracks.contains(where: { $0.id == id }) }
    }

    func reconcileFiles() {
        let missing = tracks.filter { !FileManager.default.fileExists(atPath: $0.fileURL.path) }.map(\.id)
        if !missing.isEmpty { deleteTracks(missing) } else { save() }
    }
}
