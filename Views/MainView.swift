import SwiftUI

struct MainView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @State private var tab = 0
    @State private var showNowPlaying = false

    @AppStorage("appearanceMotion") private var motion = true
    @AppStorage("appearanceGlass") private var glass = false
    @AppStorage("appearanceGradient") private var gradient = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if glass, #available(iOS 26.0, *) {
                nativeTabs
            } else {
                classicTabs
            }
        }
        .sheet(isPresented: $showNowPlaying) { NowPlayingView().environmentObject(player).environmentObject(library) }
    }

    @available(iOS 26.0, *)
    private var nativeTabs: some View {
        TabView(selection: $tab) {
            MusicHomeView(openLibrary: { tab = 1 }).tabItem { Label("Главная", systemImage: "house") }.tag(0)
            LibraryView().tabItem { Label("Медиатека", systemImage: "music.note.list") }.tag(1)
            PlaylistView().tabItem { Label("Плейлисты", systemImage: "square.stack") }.tag(2)
            AppearanceSettingsView().tabItem { Label("Настройки", systemImage: "gearshape") }.tag(3)
        }
        .tabViewBottomAccessory {
            if player.currentTrack != nil {
                MiniPlayer { showNowPlaying = true }
            }
        }
    }

    private var classicTabs: some View {
        ZStack {
            LinearGradient(colors: [Color(.systemBackground), Color.accentColor.opacity(gradient ? 0.10 : 0)],
                           startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(spacing: 0) {
                Group {
                    if tab == 0 { MusicHomeView(openLibrary: { tab = 1 }) }
                    else if tab == 1 { LibraryView() }
                    else if tab == 2 { PlaylistView() }
                    else { AppearanceSettingsView() }
                }
                if player.currentTrack != nil {
                    MiniPlayer { withAnimation(motion && !reduceMotion ? .spring(response: 0.48, dampingFraction: 0.84) : nil) { showNowPlaying = true } }
                        .padding(.horizontal, 12).padding(.bottom, 6)
                }
                HStack {
                    tabButton("Главная", icon: "house", index: 0)
                    tabButton("Медиатека", icon: "music.note.list", index: 1)
                    tabButton("Плейлисты", icon: "square.stack", index: 2)
                    tabButton("Настройки", icon: "gearshape", index: 3)
                }
                .padding(.top, 8)
                .modifier(GlassPanel(enabled: glass, radius: 28))
                .padding(.horizontal, glass ? 12 : 0)
                .padding(.bottom, glass ? 6 : 0)
                .background { if !glass { Rectangle().fill(.ultraThinMaterial) } }
            }
        }
    }

    private func tabButton(_ title: String, icon: String, index: Int) -> some View {
        Button { tab = index } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                Text(title).font(.caption2)
            }.foregroundColor(tab == index ? .accentColor : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, glass ? 8 : 0)
            .background { if glass && tab == index { Capsule().fill(Color.accentColor.opacity(0.16)) } }
            .modifier(GlassPanel(enabled: glass && tab == index, radius: 24, interactive: true))
        }.buttonStyle(.plain)
    }
}


enum AppearancePalette {
    static let names = ["Синий", "Оранжевый", "Бирюзовый", "Фиолетовый", "Розовый", "Зелёный", "Монохром"]
    static func color(_ index: Int) -> Color {
        switch index {
        case 1: return .orange
        case 2: return .teal
        case 3: return .purple
        case 4: return .pink
        case 5: return .green
        case 6: return .primary
        default: return .blue
        }
    }
}

struct AppearanceSettingsView: View {
    @AppStorage("appearanceTheme") private var theme = 0
    @AppStorage("appearanceAccent") private var accent = 0
    @AppStorage("appearanceRows") private var rows = 1
    @AppStorage("appearanceCovers") private var covers = true
    @AppStorage("appearanceGradient") private var gradient = true
    @AppStorage("appearancePlayerBackground") private var background = 0
    @AppStorage("appearanceCoverSize") private var coverSize = 1
    @AppStorage("appearanceMotion") private var motion = true
    @AppStorage("appearanceGlass") private var glass = false
    @State private var reset = false

    var body: some View {
        NavigationView {
            Form {
                Section("Тема") {
                    Picker("Оформление", selection: $theme) {
                        Text("Системная").tag(0)
                        Text("Светлая").tag(1)
                        Text("Тёмная").tag(2)
                    }.pickerStyle(.segmented)
                    Picker("Акцент", selection: $accent) {
                        ForEach(AppearancePalette.names.indices, id: \.self) { i in
                            Label(AppearancePalette.names[i], systemImage: "circle.fill")
                                .foregroundColor(AppearancePalette.color(i)).tag(i)
                        }
                    }
                    HStack {
                        ForEach(AppearancePalette.names.indices, id: \.self) { i in
                            Button { accent = i } label: {
                                Circle().fill(AppearancePalette.color(i))
                                    .frame(width: 28, height: 28)
                                    .overlay(Circle().strokeBorder(Color.primary, lineWidth: accent == i ? 3 : 0))
                            }.buttonStyle(.plain).accessibilityLabel(AppearancePalette.names[i])
                            if i < AppearancePalette.names.count - 1 { Spacer(minLength: 2) }
                        }
                    }
                }
                Section("Liquid Glass") {
                    Toggle("Стеклянный интерфейс", isOn: $glass)
                    if #available(iOS 26.0, *) {
                        Text("Нативное Liquid Glass Apple").font(.caption).foregroundColor(.secondary)
                    } else {
                        Text("Совместимый стеклянный эффект").font(.caption).foregroundColor(.secondary)
                    }
                }
                Section("Медиатека") {
                    Picker("Размер строк", selection: $rows) {
                        Text("Компактный").tag(0)
                        Text("Обычный").tag(1)
                        Text("Крупный").tag(2)
                    }
                    Toggle("Обложки в списке", isOn: $covers)
                    Toggle("Акцентный градиент", isOn: $gradient)
                }
                Section("Плеер") {
                    Picker("Фон", selection: $background) {
                        Text("Размытая обложка").tag(0)
                        Text("Акцентный градиент").tag(1)
                        Text("Однотонный").tag(2)
                    }
                    Picker("Размер обложки", selection: $coverSize) {
                        Text("Маленькая").tag(0)
                        Text("Обычная").tag(1)
                        Text("Большая").tag(2)
                    }
                    Toggle("Анимации плеера", isOn: $motion)
                }
                Section {
                    Button("Сбросить оформление", role: .destructive) { reset = true }
                    Text("BBFLP Music • r2.3").font(.caption).foregroundColor(.secondary)
                }
            }
            .navigationTitle("Персонализация")
            .confirmationDialog("Сбросить оформление?", isPresented: $reset, titleVisibility: .visible) {
                Button("Сбросить", role: .destructive) {
                    theme = 0; accent = 0; rows = 1; covers = true; gradient = true
                    background = 0; coverSize = 1; motion = true; glass = false
                }
                Button("Отмена", role: .cancel) {}
            } message: { Text("Музыка и плейлисты останутся без изменений.") }
        }.navigationViewStyle(.stack)
    }
}

struct GlassPanel: ViewModifier {
    let enabled: Bool
    var radius: CGFloat = 24
    var interactive = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ViewBuilder func body(content: Content) -> some View {
        if enabled, #available(iOS 26.0, *) {
            if interactive {
                content.glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: radius))
            } else {
                content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: radius))
            }
        } else if enabled {
            content
                .background {
                    if reduceTransparency {
                        RoundedRectangle(cornerRadius: radius).fill(Color(.secondarySystemBackground))
                    } else {
                        RoundedRectangle(cornerRadius: radius).fill(.ultraThinMaterial)
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(LinearGradient(colors: [.white.opacity(0.65), .white.opacity(0.06), Color.accentColor.opacity(0.28)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .shadow(color: .black.opacity(0.13), radius: 10, x: 0, y: 5)
        } else { content }
    }
}

struct MusicHomeView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    let openLibrary: () -> Void
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Button(action: openLibrary) {
                        Label("Вся музыка", systemImage: "music.note.list")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18))
                    }.buttonStyle(.plain)
                    if library.tracks.isEmpty {
                        Text("Добавь музыку из файлов в медиатеке.").foregroundColor(.secondary)
                    }
                    shelf("Недавно добавленные", tracks: Array(library.tracks.sorted { $0.dateAdded > $1.dateAdded }.prefix(12)))
                    shelf("Избранное", tracks: Array(library.tracks.filter { $0.favorite }.prefix(12)))
                }.padding()
            }.navigationTitle("Главная")
        }.navigationViewStyle(.stack)
    }
    private func shelf(_ title: String, tracks: [Track]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title2.bold())
            if tracks.isEmpty { Text("Пока пусто").foregroundColor(.secondary) }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(tracks) { track in
                        Button { player.play(track, queue: tracks) } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                ArtworkView(track: track, size: 136)
                                Text(track.title).font(.subheadline.bold()).lineLimit(1)
                                Text(track.artist).font(.caption).foregroundColor(.secondary).lineLimit(1)
                            }.frame(width: 136, alignment: .leading)
                        }.buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
