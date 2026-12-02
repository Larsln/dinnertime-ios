import SwiftUI

/// The frame of the screens before the app is signed in: the brand mark, a title and a line below it,
/// centered above what the screen asks for.
struct OnboardingScreen<Content: View>: View {
    private static var width: CGFloat { 420 }

    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 10) {
                    BrandMark(size: 96)
                        .padding(.bottom, 10)
                    Text(verbatim: title)
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                    Text(verbatim: subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.inkMuted)
                        .multilineTextAlignment(.center)
                }
                content
            }
            .frame(maxWidth: Self.width)
            .padding(.horizontal, 24)
            .padding(.top, 56)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
        .paperScreen()
    }
}

/// The main action of an onboarding screen: a button across the width that shows progress while it works.
struct OnboardingButton: View {
    let title: LocalizedStringKey
    var systemImage: String?
    var isProminent = true
    var isWorking = false
    let action: () -> Void

    var body: some View {
        if isProminent {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }

    private var button: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isWorking {
                    ProgressView()
                } else if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 30)
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
    }
}
