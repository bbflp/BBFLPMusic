import SwiftUI
import AVFoundation

@main
struct BBFLPMusicApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var player = AudioPlayerManager()

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(library)
                .environmentObject(player)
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
