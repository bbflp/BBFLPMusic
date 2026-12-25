import Foundation
import AVFoundation
import MediaPlayer
import SwiftUI

final class AudioPlayerManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var currentTrack: Track?
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var shuffle = false
    @Published var repeatMode: RepeatMode = .off
    @Published var volume: Float = 1

    private var audio: AVAudioPlayer?
    private weak var store: LibraryStore?
    private var timer: Timer?

    func configure(store: LibraryStore) {
        self.store = store
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch { print("Audio session: \(error)") }
        configureRemoteCommands()
    }

    func play(_ track: Track) {
        do {
            audio?.stop()
            currentTrack = track
            audio = try AVAudioPlayer(contentsOf: track.fileURL)
            audio?.delegate = self
            audio?.volume = volume
            audio?.prepareToPlay()
            audio?.play()
            duration = audio?.duration ?? track.duration
            currentTime = 0
            isPlaying = true
            startTimer()
            updateNowPlaying()
        } catch {
            isPlaying = false
            print("Playback error: \(error)")
        }
    }

    func toggle() {
        guard let audio = audio else {
            if let first = store?.tracks.first { play(first) }
            return
        }
        if audio.isPlaying { audio.pause(); isPlaying = false }
        else { audio.play(); isPlaying = true }
        updateNowPlaying()
    }

    func seek(_ value: Double) {
        audio?.currentTime = value
        currentTime = value
        updateNowPlaying()
    }

    func setVolume(_ value: Double) {
        volume = Float(value)
        audio?.volume = volume
    }

    func next() {
        guard let tracks = store?.tracks, !tracks.isEmpty else { return }
        if repeatMode == .one { seek(0); if !isPlaying { toggle() }; return }
        let index = tracks.firstIndex(where: { $0.id == currentTrack?.id }) ?? -1
        let nextIndex = shuffle ? Int.random(in: 0..<tracks.count) : index + 1
        if tracks.indices.contains(nextIndex) { play(tracks[nextIndex]) }
        else if repeatMode == .all { play(tracks[0]) }
        else { isPlaying = false }
    }

    func previous() {
        guard let tracks = store?.tracks, !tracks.isEmpty else { return }
        if currentTime > 3 { seek(0); return }
        let index = tracks.firstIndex(where: { $0.id == currentTrack?.id }) ?? 0
        let previousIndex = max(0, index - 1)
        play(tracks[previousIndex])
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if repeatMode == .one { play(currentTrack!) } else { next() }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self = self, let audio = self.audio else { return }
            self.currentTime = audio.currentTime
        }
    }

    private func updateNowPlaying() {
        guard let track = currentTrack else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let url = track.coverURL, let image = UIImage(contentsOfFile: url.path) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in self?.toggle(); return .success }
        center.pauseCommand.addTarget { [weak self] _ in self?.toggle(); return .success }
        center.nextTrackCommand.addTarget { [weak self] _ in self?.next(); return .success }
        center.previousTrackCommand.addTarget { [weak self] _ in self?.previous(); return .success }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self?.seek(e.positionTime); return .success
        }
    }
}
