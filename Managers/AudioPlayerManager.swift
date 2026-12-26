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

    @Published private(set) var sleepDeadline: Date?
    @Published private(set) var sleepRemaining: TimeInterval = 0
    @Published var stopAfterTrack = false

    func setSleepTimer(minutes: Int) {
        stopAfterTrack = false
        sleepDeadline = Date().addingTimeInterval(Double(minutes) * 60)
        sleepRemaining = Double(minutes) * 60
        if timer == nil { startTimer() }
    }

    func cancelSleepTimer() {
        sleepDeadline = nil
        sleepRemaining = 0
        stopAfterTrack = false
    }

    private func checkSleepTimer() {
        guard let deadline = sleepDeadline else { return }
        sleepRemaining = max(0, deadline.timeIntervalSinceNow)
        if sleepRemaining == 0 { cancelSleepTimer(); pause() }
    }

    private var audio: AVAudioPlayer?
    private weak var store: LibraryStore?
    private var timer: Timer?
    private var remoteConfigured = false

    func configure(store: LibraryStore) {
        self.store = store
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch { print("Audio session: \(error)") }
        configureRemoteCommands()
    }

    func play(_ track: Track, queue: [Track]? = nil) {
        if let queue { store?.setQueue(queue) }
        else if !(store?.queueTrackIDs.contains(track.id) ?? false) {
            store?.setQueue(store?.tracks ?? [track])
        }
        do {
            let newAudio = try AVAudioPlayer(contentsOf: track.fileURL)
            audio?.delegate = nil
            audio?.stop()
            audio = newAudio
            currentTrack = track
            audio?.delegate = self
            audio?.volume = volume
            audio?.prepareToPlay()
            let started = audio?.play() ?? false
            duration = audio?.duration ?? track.duration
            currentTime = 0
            isPlaying = started
            startTimer()
            updateNowPlaying()
        } catch {
            isPlaying = audio?.isPlaying ?? false
            updateNowPlaying()
            print("Playback error: \(error)")
        }
    }

    func playNext(_ track: Track) {
        store?.insertNext(track, after: currentTrack?.id)
    }

    func addToQueue(_ track: Track) {
        store?.enqueue(track)
    }

    func clearIfCurrent(_ track: Track) {
        guard currentTrack?.id == track.id else { return }
        audio?.delegate = nil
        audio?.stop()
        audio = nil
        cancelSleepTimer()
        timer?.invalidate()
        timer = nil
        currentTrack = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func toggle() {
        if audio?.isPlaying == true { pause() } else { resume() }
    }

    func pause() {
        audio?.pause()
        isPlaying = false
        currentTime = audio?.currentTime ?? currentTime
        updateNowPlaying()
    }

    func resume() {
        guard let audio = audio else {
            if let first = store?.queuedTracks.first ?? store?.tracks.first { play(first) }
            return
        }
        if audio.currentTime >= audio.duration { audio.currentTime = 0 }
        isPlaying = audio.play()
        currentTime = audio.currentTime
        updateNowPlaying()
    }

    func seek(_ value: Double) {
        guard let audio = audio, value.isFinite else { return }
        audio.currentTime = min(max(0, value), audio.duration)
        currentTime = audio.currentTime
        isPlaying = audio.isPlaying
        updateNowPlaying()
    }

    func setVolume(_ value: Double) {
        volume = Float(value)
        audio?.volume = volume
    }

    func next() {
        guard let store else { return }
        var tracks = store.queuedTracks
        if tracks.isEmpty { tracks = store.tracks; store.setQueue(tracks) }
        guard !tracks.isEmpty else { return }
        let index = tracks.firstIndex(where: { $0.id == currentTrack?.id }) ?? -1
        let choices = tracks.indices.filter { $0 != index }
        let nextIndex = shuffle ? (choices.randomElement() ?? index + 1) : index + 1
        if tracks.indices.contains(nextIndex) { play(tracks[nextIndex]) }
        else if repeatMode == .all { play(tracks[0]) }
        else { pause() }
    }

    func previous() {
        guard let store else { return }
        let tracks = store.queuedTracks.isEmpty ? store.tracks : store.queuedTracks
        guard !tracks.isEmpty else { return }
        if currentTime > 3 { seek(0); return }
        let index = tracks.firstIndex(where: { $0.id == currentTrack?.id }) ?? 0
        play(tracks[max(0, index - 1)])
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.audio === player else { return }
            self.isPlaying = false
            let expired = self.sleepDeadline.map { $0 <= Date() } ?? false
            self.checkSleepTimer()
            if expired { return }
            if self.stopAfterTrack {
                self.cancelSleepTimer()
                self.pause()
                return
            }
            if flag, self.repeatMode == .one, let track = self.currentTrack {
                self.play(track)
            } else if flag {
                self.next()
            } else {
                self.pause()
            }
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.checkSleepTimer()
            if let audio = self.audio { self.currentTime = audio.currentTime }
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
        guard !remoteConfigured else { return }
        remoteConfigured = true
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.resume() }; return .success }
        center.pauseCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.pause() }; return .success }
        center.nextTrackCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.next() }; return .success }
        center.previousTrackCommand.addTarget { [weak self] _ in DispatchQueue.main.async { self?.previous() }; return .success }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let position = e.positionTime
            DispatchQueue.main.async { self?.seek(position) }
            return .success
        }
    }
}
