import SwiftUI

struct PlaylistView: View {
    @EnvironmentObject var library: LibraryStore
    @State private var showCreate = false
    @State private var name = ""
    @State private var editingPlaylist: Playlist?
    @State private var editedName = ""

    var body: some View {
        NavigationView {
            List {
                ForEach(library.playlists) { playlist in
                    NavigationLink(destination: PlaylistDetailView(playlist: playlist)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(playlist.name).font(.headline)
                            Text("\\(playlist.trackIDs.count) треков").font(.caption).foregroundColor(.secondary)
                        }.padding(.vertical, 5)
                    }
                    .contextMenu {
                        Button("Переименовать", systemImage: "pencil") {
                            editingPlaylist = playlist
                            editedName = playlist.name
                        }
                        Button(role: .destructive) {
                            library.deletePlaylist(playlist.id)
                        } label: { Label("Удалить плейлист", systemImage: "trash") }
                    }
                }
                .onDelete { offsets in offsets.map { library.playlists[$0].id }.forEach(library.deletePlaylist) }
            }
            .navigationTitle("Плейлисты")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showCreate = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showCreate) {
                NavigationView {
                    Form { TextField("Название", text: $name) }
                        .navigationTitle("Новый плейлист")
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button("Отмена") { name = ""; showCreate = false } }
                            ToolbarItem(placement: .confirmationAction) { Button("Создать") { library.createPlaylist(name); name = ""; showCreate = false } }
                        }
                }
            }
            .sheet(item: $editingPlaylist) { playlist in
                NavigationView {
                    Form { TextField("Название", text: $editedName) }
                        .navigationTitle("Переименовать")
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button("Отмена") { editingPlaylist = nil } }
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Сохранить") { library.renamePlaylist(playlist.id, to: editedName); editingPlaylist = nil }
                            }
                        }
                }
            }
        }
    }
}

struct PlaylistDetailView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    let playlist: Playlist
    @State private var showAdd = false
    @State private var selectedIDs = Set<UUID>()

    var current: [Track] {
        (library.playlists.first { $0.id == playlist.id }?.trackIDs ?? [])
            .compactMap { id in library.tracks.first { $0.id == id } }
    }

    var body: some View {
        List {
            ForEach(current) { track in
                HStack {
                    Button { player.play(track, queue: current) } label: { TrackRow(track: track) }
                        .buttonStyle(.plain)
                    Spacer(minLength: 0)
                    Button { library.remove(track, from: playlist.id) } label: {
                        Image(systemName: "minus.circle").foregroundColor(.secondary)
                    }.buttonStyle(.borderless)
                }
            }
            .onMove { library.movePlaylistTracks(playlistID: playlist.id, from: $0, to: $1) }
        }
        .environment(\\.editMode, .constant(.active))
        .navigationTitle(playlist.name)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Добавить") { showAdd = true }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationView {
                List(library.tracks) { track in
                    Button {
                        if selectedIDs.contains(track.id) { selectedIDs.remove(track.id) }
                        else { selectedIDs.insert(track.id) }
                    } label: {
                        HStack {
                            TrackRow(track: track)
                            Spacer()
                            Image(systemName: selectedIDs.contains(track.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selectedIDs.contains(track.id) ? .accentColor : .secondary)
                        }
                    }.buttonStyle(.plain)
                }
                .navigationTitle("Добавить треки")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Готово") {
                            library.add(library.tracks.filter { selectedIDs.contains($0.id) }, to: playlist.id)
                            selectedIDs.removeAll()
                            showAdd = false
                        }
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Отмена") { selectedIDs.removeAll(); showAdd = false }
                    }
                }
            }
        }
    }
}
