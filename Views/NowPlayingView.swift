import SwiftUI
import Photos

struct NowPlayingView: View {
    @EnvironmentObject var player: AudioPlayerManager
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) var dismiss
    @State private var scrubbing = false
    @State private var scrubTime = 0.0
    @State private var showPhotoPicker = false
    @State private var showQueue = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSleep = false
    @AppStorage("appearanceGlass") private var glass = false
    @AppStorage("appearanceMotion") private var motion = true
    @AppStorage("appearancePlayerBackground") private var backgroundStyle = 0
    @AppStorage("appearanceCoverSize") private var coverSize = 1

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
                        Button { showSleep = true } label: { Label("Таймер сна", systemImage: "moon.zzz") }
                        Button { showQueue = true } label: { Label("Очередь воспроизведения", systemImage: "text.line.first.and.arrowtriangle.forward") }
                        Button { showPhotoPicker = true } label: { Label("Изменить обложку", systemImage: "photo") }
                        Button { player.shuffle.toggle() } label: { Label(player.shuffle ? "Выключить перемешивание" : "Перемешать", systemImage: "shuffle") }
                        Button("Повтор: \(player.repeatMode.rawValue)") {
                            let all = RepeatMode.allCases
                            player.repeatMode = all[(all.firstIndex(of: player.repeatMode)! + 1) % all.count]
                        }
                    } label: { Image(systemName: "ellipsis").font(.title3) }
                }.padding(.horizontal, 24)

                if let track = player.currentTrack {
                    ArtworkView(track: track, size: min(coverSize == 0 ? 220 : coverSize == 2 ? 350 : 310, UIScreen.main.bounds.width - 64, UIScreen.main.bounds.height * 0.36))
                        .id(track.id)
                        .transition(.opacity)
                        .scaleEffect(player.isPlaying || !motion || reduceMotion ? 1 : 0.94)
                        .animation(reduceMotion || !motion ? nil : .easeInOut(duration: 0.25), value: player.isPlaying)
                        .animation(reduceMotion || !motion ? nil : .easeInOut(duration: 0.25), value: track.id)
                        .padding(.top, 12)
                        .onTapGesture { showPhotoPicker = true }
                    VStack(spacing: 8) {
                        Text(track.title).font(.title2.bold()).lineLimit(1)
                        HStack(spacing: 8) {
                            Text(track.artist).font(.headline).foregroundColor(.secondary)
                            Button { library.toggleFavorite(track) } label: {
                                Image(systemName: library.tracks.first(where: { $0.id == track.id })?.favorite == true ? "heart.fill" : "heart")
                                    .foregroundColor(.pink).font(.title3)
                            }.buttonStyle(.plain)
                        }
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
                                .background { if !glass { Circle().fill(.ultraThinMaterial) } }
                                .modifier(GlassPanel(enabled: glass, radius: 38, interactive: true))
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
                    .padding(.vertical, glass ? 8 : 0)
                    .padding(.horizontal, glass ? 8 : 0)
                    .modifier(GlassPanel(enabled: glass, radius: 36))
                    HStack(spacing: 32) {
                        Button { player.seek(player.currentTime - 15) } label: { Image(systemName: "gobackward.15") }
                        Button { showSleep = true } label: {
                            Label(player.stopAfterTrack ? "До конца" : player.sleepDeadline != nil ? timeString(player.sleepRemaining) : "Сон", systemImage: "moon.zzz")
                                .font(.subheadline.monospacedDigit())
                        }
                        Button { showQueue = true } label: { Image(systemName: "list.bullet") }
                        Button { player.seek(player.currentTime + 15) } label: { Image(systemName: "goforward.15") }
                    }.font(.title3)
                    .padding(glass ? 10 : 0)
                    .modifier(GlassPanel(enabled: glass, radius: 24))
                    HStack {
                        Image(systemName: "speaker.fill")
                        Slider(value: Binding(get: { Double(player.volume) }, set: { player.setVolume($0) }))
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
        .confirmationDialog("Таймер сна", isPresented: $showSleep, titleVisibility: .visible) {
            ForEach([5, 15, 30, 45, 60, 90], id: \.self) { minutes in
                Button("\(minutes) мин") { player.setSleepTimer(minutes: minutes) }
            }
            Button("После текущего трека") { player.cancelSleepTimer(); player.stopAfterTrack = true }
            Button("Отключить таймер", role: .destructive) { player.cancelSleepTimer() }
            Button("Отмена", role: .cancel) {}
        }
        .sheet(isPresented: $showQueue) {
            QueueView().environmentObject(library).environmentObject(player)
        }
    }

    private var background: some View {
        ZStack {
            if backgroundStyle == 2 {
                Color(.systemBackground)
            } else if backgroundStyle == 0, let url = player.currentTrack?.coverURL,
               let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image).resizable().scaledToFill().blur(radius: 55).overlay(.ultraThinMaterial)
            } else {
                LinearGradient(colors: [Color.accentColor.opacity(0.35), Color(.systemBackground)], startPoint: .top, endPoint: .bottom)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).clipped().ignoresSafeArea()
    }
}

struct QueueView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                if library.queuedTracks.isEmpty {
                    Text("Очередь пока пуста").foregroundColor(.secondary)
                }
                ForEach(library.queuedTracks) { track in
                    HStack {
                        Button { player.play(track) } label: {
                            HStack(spacing: 10) {
                                ArtworkView(track: track, size: 42)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(track.title).lineLimit(1)
                                    Text(track.id == player.currentTrack?.id ? "Сейчас играет" : track.artist)
                                        .font(.caption).foregroundColor(track.id == player.currentTrack?.id ? .accentColor : .secondary)
                                }
                            }
                        }.buttonStyle(.plain)
                        Spacer()
                        Button { library.removeFromQueue(track) } label: {
                            Image(systemName: "xmark.circle").foregroundColor(.secondary)
                        }.buttonStyle(.borderless)
                    }
                }
                .onMove { library.moveQueue(from: $0, to: $1) }
            }
            .navigationTitle("Очередь")
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Text("Треков: \(library.queuedTracks.count)")
                    Spacer()
                    Text(timeString(library.queuedTracks.reduce(0) { $0 + $1.duration }))
                }.font(.caption).padding().background(.regularMaterial)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Готово") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) { EditButton() }
            }
        }
    }
}

struct ContentUnavailableViewCompat: View {
    var body: some View {
        VStack { Image(systemName: "music.note").font(.largeTitle); Text("Выберите трек") }
            .foregroundColor(.secondary)
    }
}
