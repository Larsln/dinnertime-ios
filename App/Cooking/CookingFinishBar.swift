import DinnertimeKit
import SwiftUI

/// The button below the recipe of a planned meal that ends cooking: what was checked off leaves the pantry.
struct CookingFinishBar: View {
    let cooking: CookingSession

    var body: some View {
        Button {
            Task {
                await cooking.finish()
            }
        } label: {
            Label("Cooked", systemImage: "frying.pan")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .disabled(cooking.isWorking)
        .padding(.horizontal, CardRowMetrics.margin)
        .padding(.vertical, 8)
        .background(.paper)
        .accessibilityIdentifier("cooking-done")
    }
}

/// Shows what follows the end of cooking: the question about lines that were not checked off, and then the
/// rating of the meal.
private struct CookingSteps: ViewModifier {
    let session: AppSession
    @Bindable var cooking: CookingSession

    @State private var rated: MealPlanEntry?
    @State private var today: TodayModel?

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: asksOpenLines, onDismiss: offerRating) {
                CookingOpenLinesSheet(cooking: cooking)
            }
            .sheet(item: $rated) { entry in
                MealRatingSheet(model: today ?? TodayModel(session: session), entry: entry)
            }
            .onChange(of: cooking.isCooked) {
                if !cooking.wasAsked {
                    offerRating()
                }
            }
            .errorAlert($cooking.errorMessage)
    }

    private var asksOpenLines: Binding<Bool> {
        Binding(get: { cooking.openLines != nil }, set: { if !$0 { cooking.openLines = nil } })
    }

    private func offerRating() {
        if cooking.isCooked {
            today = TodayModel(session: session)
            rated = cooking.meal
        }
    }
}

extension View {
    /// Asks what is still open when cooking a meal ends, and lets the meal be rated once it is cooked.
    func followsCooking(_ cooking: CookingSession, session: AppSession) -> some View {
        modifier(CookingSteps(session: session, cooking: cooking))
    }
}
