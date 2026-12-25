import SwiftUI

struct PlaylistView: View {
    @EnvironmentObject var library: LibraryStore
    @State private var showCreate = false
    @State private var name = ""

    var body: some View {
        NavigationView {
            List {
                ForEach(library.playlists) { playlist in
                    NavigationLink(destination: PlaylistDetailView(playlist: playlist)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(playlist.name).font(.headline)
                            Text("\(playlist.trackIDs.count) треков").font(.caption).foregroundColor(.secondary)
                        }.padding(.vertical, 5)
                    }
                }.onDelete { offsets in
                    offsets.map { library.playlists[$0].id }.forEach(library.deletePlaylist)
                }
            }
            .navigationTitle("Плейлисты")
            .toolbar { Button { showCreate = true } label: { Image(systemName: "plus") } }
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
        }
    }
}

struct PlaylistDetailView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    let playlist: Playlist
    @State private var showAdd = false

    var current: [Track] { (library.playlists.first { $0.id == playlist.id }?.trackIDs ?? []).compactMap { id in library.tracks.first { $0.id == id } } }

    var body: some View {
        List {
            ForEach(current) { track in
                Button { player.play(track) } label: { TrackRow(track: track) }.buttonStyle(.plain)
            }
        }
        .navigationTitle(playlist.name)
        .toolbar { Button("Добавить") { showAdd = true } }
        .sheet(isPresented: $showAdd) {
            NavigationView {
                List(library.tracks) { track in
                    Button {
                        library.add(track, to: playlist.id)
                    } label: { TrackRow(track: track) }
                }.navigationTitle("Добавить треки")
            }
        }
    }
}
