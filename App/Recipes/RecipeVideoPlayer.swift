import AVKit
import SwiftUI

/// Plays the kept video of a recipe across the screen, with a button that closes it.
///
/// The sound plays even when the phone is set to silent, as in other video players.
struct RecipeVideoPlayer: View {
    @State private var player: AVPlayer
    @Environment(\.dismiss) private var dismiss

    init(url: URL) {
        _player = State(initialValue: AVPlayer(url: url))
    }

    var body: some View {
        VideoPlayer(player: player)
            .ignoresSafeArea()
            .background(.black)
            .overlay(alignment: .topLeading) {
                Button("Close", systemImage: "xmark") {
                    dismiss()
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .padding()
            }
            .onAppear {
                try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
                player.play()
            }
            .onDisappear {
                player.pause()
            }
    }
}
