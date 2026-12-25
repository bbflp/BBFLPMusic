import SwiftUI

struct ArtworkView: View {
    let track: Track
    var size: CGFloat = 60
    var body: some View {
        Group {
            if let url = track.coverURL, let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [.purple.opacity(0.8), .blue.opacity(0.7)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").font(.system(size: size * 0.36, weight: .light)).foregroundColor(.white)
                }
            }
        }
        .frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: size * 0.19))
        .shadow(color: .black.opacity(0.16), radius: 8, y: 4)
    }
}
