import DinnertimeKit
import SwiftUI

/// One proposal of the planner with why it goes with the others, and the buttons that lock it or ask for another recipe.
struct ProposalRow: View {
    private static let imageSize: CGFloat = 48

    let proposal: MealProposal
    let isLocked: Bool
    /// The side offered with the recipe, if any, and whether it is saved with the meal.
    var side: RecipeSummary?
    var servesSide = false
    var onToggleSide: () -> Void = {}
    let onToggleLock: () -> Void
    let onReroll: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            VStack(spacing: 0) {
                Text(verbatim: proposal.date.dayNumberText)
                    .font(.headline)
                    .monospacedDigit()
                Text(verbatim: proposal.date.weekdayText)
                    .font(.caption2)
                    .foregroundStyle(.inkMuted)
            }
            .frame(width: 34)
            CoverImage(url: proposal.recipe.coverThumbURL ?? proposal.recipe.coverURL)
                .frame(width: Self.imageSize, height: Self.imageSize)
                .clipShape(.field)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: proposal.recipe.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                Text(verbatim: details)
                    .font(.caption)
                    .foregroundStyle(.inkMuted)
                if let side {
                    ProposalSideToggle(side: side, isServed: servesSide, onToggle: onToggleSide)
                        .padding(.top, 2)
                }
                PlanReasonList(reasons: proposal.reasons)
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
            Button(isLocked ? "Unlock" : "Lock", systemImage: isLocked ? "lock.fill" : "lock.open", action: onToggleLock)
                .tint(isLocked ? .accent : .inkMuted)
                .labelStyle(.iconOnly)
            Button("Reroll", systemImage: "dice", action: onReroll)
                .disabled(isLocked)
                .labelStyle(.iconOnly)
        }
        .buttonStyle(.borderless)
    }

    private var details: String {
        [proposal.meal.label, proposal.recipe.totalTimeText].compactMap { $0 }.joined(separator: " · ")
    }
}
