import Foundation
import AVFoundation

enum MetadataExtractor {
    static func read(from url: URL, completion: @escaping (String, String, String, TimeInterval, Data?) -> Void) {
        let asset = AVURLAsset(url: url)
        let keys = ["commonMetadata", "duration"]
        asset.loadValuesAsynchronously(forKeys: keys) {
            var title = url.deletingPathExtension().lastPathComponent
            var artist = "Неизвестный исполнитель"
            var album = "Неизвестный альбом"
            var duration: TimeInterval = 0
            var artwork: Data?

            if asset.statusOfValue(forKey: "duration", error: nil) == .loaded {
                let seconds = CMTimeGetSeconds(asset.duration)
                duration = seconds.isFinite ? seconds : 0
            }
            if asset.statusOfValue(forKey: "commonMetadata", error: nil) == .loaded {
                for item in asset.commonMetadata {
                    guard let key = item.commonKey?.rawValue else { continue }
                    switch key {
                    case AVMetadataKey.commonKeyTitle.rawValue:
                        title = (item.value as? String) ?? title
                    case AVMetadataKey.commonKeyArtist.rawValue:
                        artist = (item.value as? String) ?? artist
                    case AVMetadataKey.commonKeyAlbumName.rawValue:
                        album = (item.value as? String) ?? album
                    case AVMetadataKey.commonKeyArtwork.rawValue:
                        artwork = item.dataValue
                    default: break
                    }
                }
            }
            DispatchQueue.main.async { completion(title, artist, album, duration, artwork) }
        }
    }
}
