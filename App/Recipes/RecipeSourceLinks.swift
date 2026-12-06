import DinnertimeKit
import SwiftUI

/// Where a recipe comes from: the copy of its video the server keeps, played in the app, its caption and the link to the original.
///
/// The copy is streamed from the server, so it needs a connection.
struct RecipeSourceLinks: View {
    let recipe: Recipe

    @State private var playsVideo = false
    @State private var showsCaption = false
    @Environment(AppSession.self) private var session

    var body: some View {
        if let video = recipe.videoURL {
            Button("Watch video", systemImage: "play.rectangle") {
                playsVideo = true
            }
            .fullScreenCover(isPresented: $playsVideo) {
                RecipeVideoPlayer(url: session.absoluteURL(for: video))
            }
        }
        if let caption = recipe.sourceCaption {
            Button("Video caption", systemImage: "captions.bubble") {
                showsCaption = true
            }
            .sheet(isPresented: $showsCaption) {
                RecipeCaptionSheet(caption: caption)
            }
        }
        if let url = recipe.sourceURL {
            Link(destination: url) {
                Label("View original", systemImage: "safari")
            }
        }
    }
}
