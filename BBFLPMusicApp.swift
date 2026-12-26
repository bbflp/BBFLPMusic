import SwiftUI
import AVFoundation

@main
struct BBFLPMusicApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var player = AudioPlayerManager()

    @AppStorage("appearanceTheme") private var theme = 0
    @AppStorage("appearanceAccent") private var accent = 0

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(library)
                .environmentObject(player)
                .accentColor(AppearancePalette.color(accent))
                .preferredColorScheme(theme == 1 ? .light : theme == 2 ? .dark : nil)
                .onAppear {
                    player.configure(store: library)
                    library.reconcileFiles()
                }
                .onOpenURL { url in
                    ImportCoordinator.shared.importURL(url, into: library)
                }
        }
    }
}
