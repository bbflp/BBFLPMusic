import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @State private var search = ""
    @State private var sort = 0
    @State private var showImporter = false

    var visible: [Track] {
        let filtered = library.tracks.filter {
            search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) ||
            $0.artist.localizedCaseInsensitiveContains(search) || $0.album.localizedCaseInsensitiveContains(search)
        }
        switch sort {
        case 1: return filtered.sorted { $0.artist.localizedCaseInsensitiveCompare($1.artist) == .orderedAscending }
        case 2: return filtered.sorted { $0.dateAdded > $1.dateAdded }
        default: return filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                HStack {
                    Text("Моя музыка").font(.largeTitle.bold())
                    Spacer()
                    Button { showImporter = true } label: {
                        Image(systemName: "plus").font(.title3.bold()).padding(12)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }.padding(.horizontal)
                HStack {
                    Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                    TextField("Поиск музыки", text: $search)
                    Menu {
                        Button("По названию") { sort = 0 }
                        Button("По исполнителю") { sort = 1 }
                        Button("По дате добавления") { sort = 2 }
                    } label: { Image(systemName: "arrow.up.arrow.down").padding(8) }
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)
                List {
                    ForEach(visible) { track in
                        Button { player.play(track) } label: { TrackRow(track: track) }
                            .buttonStyle(.plain).listRowBackground(Color.clear)
                    }
                    .onDelete { library.delete(at: $0, from: visible) }
                }
                .listStyle(.plain)
            }
            .padding(.top, 10)
            .navigationBarHidden(true)
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.audio, .mp3, .mpeg4Audio, .wav],
                          allowsMultipleSelection: true) { result in
                if case .success(let urls) = result {
                    urls.forEach { ImportCoordinator.shared.importURL($0, into: library) }
                }
            }
        }
    }
}

struct TrackRow: View {
    let track: Track
    var body: some View {
        HStack(spacing: 12) {
            ArtworkView(track: track, size: 54)
            VStack(alignment: .leading, spacing: 4) {
                Text(track.title).font(.system(.body, design: .rounded).weight(.semibold)).lineLimit(1)
                Text(track.artist).font(.caption).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer()
            Text(timeString(track.duration)).font(.caption2.monospacedDigit()).foregroundColor(.secondary)
        }.padding(.vertical, 4)
    }
}

func timeString(_ seconds: TimeInterval) -> String {
    guard seconds.isFinite else { return "0:00" }
    return String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
}
