import SwiftUI

struct MiniPlayer: View {
    @EnvironmentObject var player: AudioPlayerManager
    @AppStorage("appearanceGlass") private var glass = false
    let open: () -> Void

    var body: some View {
        if glass, #available(iOS 26.0, *) {
            controls.padding(.horizontal, 12).padding(.vertical, 4)
        } else {
            controls.padding(10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button(action: open) {
                HStack(spacing: 10) {
                    if let track = player.currentTrack { ArtworkView(track: track, size: 38) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.currentTrack?.title ?? "Не играет").font(.subheadline.bold()).lineLimit(1)
                        Text(player.currentTrack?.artist ?? "").font(.caption).foregroundColor(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button { player.previous() } label: { Image(systemName: "backward.end.fill") }.buttonStyle(.plain)
            Button { player.toggle() } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title2)
            }.buttonStyle(.plain)
            Button { player.next() } label: { Image(systemName: "forward.end.fill") }.buttonStyle(.plain)
        }
    }
}
