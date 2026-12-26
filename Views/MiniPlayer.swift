import SwiftUI

struct MiniPlayer: View {
    @EnvironmentObject var player: AudioPlayerManager
    @AppStorage("appearanceGlass") private var glass = false
    let open: () -> Void

    var body: some View {
        if glass, #available(iOS 26.0, *) {
            controls.padding(.horizontal, 12).padding(.vertical, 7)
        } else {
            controls.padding(10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26))
        }
    }

    private var controls: some View {
        HStack(spacing: 8) {
            Button(action: open) {
                HStack(spacing: 10) {
                    if let track = player.currentTrack { ArtworkView(track: track, size: 52) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.currentTrack?.title ?? "Не играет").font(.subheadline.bold()).lineLimit(2)
                        Text(player.currentTrack?.artist ?? "").font(.caption).foregroundColor(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
            
            Button { player.toggle() } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title2)
            }.buttonStyle(.plain)
            Button { player.next() } label: { Image(systemName: "forward.end.fill") }.buttonStyle(.plain)
        }
    }
}
