import SwiftUI

struct MainView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @State private var tab = 0
    @State private var showNowPlaying = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(.systemBackground), Color.accentColor.opacity(0.10)],
                           startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(spacing: 0) {
                Group {
                    if tab == 0 { LibraryView() }
                    else { PlaylistView() }
                }
                if player.currentTrack != nil {
                    MiniPlayer { withAnimation(.spring(response: 0.48, dampingFraction: 0.84)) { showNowPlaying = true } }
                        .padding(.horizontal, 12).padding(.bottom, 6)
                }
                HStack {
                    tabButton("Музыка", icon: "music.note.list", index: 0)
                    tabButton("Плейлисты", icon: "square.stack", index: 1)
                }
                .padding(.top, 8).background(.ultraThinMaterial)
            }
        }
        .sheet(isPresented: $showNowPlaying) { NowPlayingView().environmentObject(player).environmentObject(library) }
        .preferredColorScheme(nil)
    }

    private func tabButton(_ title: String, icon: String, index: Int) -> some View {
        Button { tab = index } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                Text(title).font(.caption2)
            }.foregroundColor(tab == index ? .accentColor : .secondary)
            .frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }
}
