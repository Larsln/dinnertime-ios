import DinnertimeKit
import SwiftUI

/// The side offered with a proposal as a chip that takes it off the meal and puts it back.
struct ProposalSideToggle: View {
    let side: RecipeSummary
    let isServed: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            Label {
                Text("with \(side.title)")
                    .strikethrough(!isServed)
                    .lineLimit(1)
            } icon: {
                Image(systemName: isServed ? "checkmark.circle.fill" : "circle")
            }
            .font(.caption.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(isServed ? Color.accentDeep : Color.inkMuted)
            .background(isServed ? Color.accentSoft : Color.sunken, in: .capsule)
        }
        .accessibilityAddTraits(isServed ? .isSelected : [])
        .accessibilityHint(isServed ? "Plan without this side" : "Plan with this side")
    }
}
