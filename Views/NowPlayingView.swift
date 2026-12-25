import SwiftUI
import Photos

struct NowPlayingView: View {
    @EnvironmentObject var player: AudioPlayerManager
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) var dismiss
    @State private var scrubbing = false
    @State private var scrubTime = 0.0
    @State private var showPhotoPicker = false
    @State private var selectedImage: UIImage?

    var body: some View {
        ZStack {
            background.allowsHitTesting(false)
            VStack(spacing: 22) {
                HStack {
                    Button { dismiss() } label: { Image(systemName: "chevron.down").font(.title3.bold()) }
                    Spacer()
                    Text("СЕЙЧАС ИГРАЕТ").font(.caption.bold()).tracking(2)
                    Spacer()
                    Menu {
                        Button("Изменить обложку") { showPhotoPicker = true }
                        Button(player.shuffle ? "Выключить перемешивание" : "Перемешать") { player.shuffle.toggle() }
                        Button("Повтор: \(player.repeatMode.rawValue)") {
                            let all = RepeatMode.allCases
                            player.repeatMode = all[(all.firstIndex(of: player.repeatMode)! + 1) % all.count]
                        }
                    } label: { Image(systemName: "ellipsis").font(.title3) }
                }.padding(.horizontal, 24)

                if let track = player.currentTrack {
                    ArtworkView(track: track, size: 310)
                        .padding(.top, 12)
                        .onTapGesture { showPhotoPicker = true }
                    VStack(spacing: 6) {
                        Text(track.title).font(.title2.bold()).lineLimit(1)
                        Text(track.artist).font(.headline).foregroundColor(.secondary)
                    }.padding(.horizontal, 24)
                    VStack(spacing: 8) {
                        Slider(value: Binding(get: { scrubbing ? scrubTime : player.currentTime },
                                              set: { scrubTime = $0 }), 
                               in: 0...max(player.duration, 1),
                               onEditingChanged: { editing in
                                   if editing {
                                       scrubTime = player.currentTime
                                       scrubbing = true
                                   } else {
                                       if scrubbing { player.seek(scrubTime) }
                                       scrubbing = false
                                   }
                               })
                        .disabled(player.duration <= 0)
                        .onChange(of: player.currentTrack?.id) { _ in scrubbing = false }
                        HStack {
                            Text(timeString(scrubbing ? scrubTime : player.currentTime))
                            Spacer()
                            Text(timeString(player.duration))
                        }.font(.caption.monospacedDigit()).foregroundColor(.secondary)
                    }.padding(.horizontal, 26)

                    HStack(spacing: 38) {
                        Button { player.shuffle.toggle() } label: {
                            Image(systemName: "shuffle").foregroundColor(player.shuffle ? .accentColor : .primary)
                        }
                        Button { player.previous() } label: { Image(systemName: "backward.end.fill") }
                        Button { player.toggle() } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 28, weight: .bold)).frame(width: 76, height: 76)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        Button { player.next() } label: { Image(systemName: "forward.end.fill") }
                        Button {
                            let all = RepeatMode.allCases
                            player.repeatMode = all[(all.firstIndex(of: player.repeatMode)! + 1) % all.count]
                        } label: {
                            Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                                .foregroundColor(player.repeatMode == .off ? .primary : .accentColor)
                        }
                    }.font(.title2)
                    HStack {
                        Image(systemName: "speaker.fill")
                        Slider(value: Binding(get: { Double(player.volume) },
                                              set: { player.setVolume($0) }))
                        Image(systemName: "speaker.wave.3.fill")
                    }.padding(.horizontal, 30).foregroundColor(.secondary)
                } else {
                    ContentUnavailableViewCompat()
                }
                Spacer(minLength: 10)
            }.padding(.top, 16)
        }
        .sheet(isPresented: $showPhotoPicker) {
            PhotoPicker { image in
                if let data = image.jpegData(compressionQuality: 0.92),
                   let id = player.currentTrack?.id {
                    library.updateCover(trackID: id, imageData: data)
                }
            }
        }
    }

    private var background: some View {
        ZStack {
            if let url = player.currentTrack?.coverURL,
               let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image).resizable().scaledToFill().blur(radius: 55).overlay(.ultraThinMaterial)
            } else {
                LinearGradient(colors: [.indigo, .black], startPoint: .top, endPoint: .bottom)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).clipped().ignoresSafeArea()
    }
}

struct ContentUnavailableViewCompat: View {
    var body: some View {
        VStack { Image(systemName: "music.note").font(.largeTitle); Text("Выберите трек") }
            .foregroundColor(.secondary)
    }
}
