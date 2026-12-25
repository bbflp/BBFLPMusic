import SwiftUI

struct MiniPlayer: View {
    @EnvironmentObject var player: AudioPlayerManager
    let open: () -> Void
    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                if let track = player.currentTrack { ArtworkView(track: track, size: 46) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(player.currentTrack?.title ?? "Не играет").font(.subheadline.bold()).lineLimit(1)
                    Text(player.currentTrack?.artist ?? "").font(.caption).foregroundColor(.secondary).lineLimit(1)
                }
                Spacer()
                Button { player.previous() } label: { Image(systemName: "backward.end.fill") }
                    .buttonStyle(.plain)
                Button { player.toggle() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title3)
                }.buttonStyle(.plain)
                Button { player.next() } label: { Image(systemName: "forward.end.fill") }
                    .buttonStyle(.plain)
            }
            .padding(10).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.16), lineWidth: 1))
        }.buttonStyle(.plain)
    }
}
