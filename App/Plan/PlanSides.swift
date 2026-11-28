import DinnertimeKit
import SwiftUI

/// The sides of a planned meal and the ingredients made at home for it as small rows below it in the list of a day.
///
/// A row opens the recipe with the portions of the side or part. Pressing it offers to rate the portion of a side
/// or to remove it; removing a part buys its product again.
struct PlanSideRows: View {
    private static let columnSpacing: CGFloat = 12

    let entry: MealPlanEntry
    let model: PlanModel

    var body: some View {
        ForEach(model.companions(of: entry)) { side in
            NavigationLink(value: model.plannedRecipe(side)) {
                HStack(spacing: Self.columnSpacing) {
                    Color.clear
                        .frame(width: PlanDayMarker.width, height: 1)
                    PlanSideLabel(side: side, verdict: model.ownVerdict(on: side))
                        .padding(.leading, CardRowMetrics.padding)
                }
            }
            .cardRow(side.isCooked ? .sunken : .surface, shape: .tile, leading: PlanDayMarker.width + Self.columnSpacing)
            .contextMenu {
                PlanSideMenu(side: side, model: model)
            }
            .swipeActions(edge: .trailing) {
                PlanSideRemoval(side: side, model: model)
            }
        }
    }
}

/// The sides of a planned meal and the ingredients made at home for it as small cards below it in the column of a day.
struct PlanSideCards: View {
    let entry: MealPlanEntry
    let model: PlanModel

    var body: some View {
        ForEach(model.companions(of: entry)) { side in
            NavigationLink(value: model.plannedRecipe(side)) {
                PlanSideLabel(side: side, verdict: model.ownVerdict(on: side))
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .surface(side.isCooked ? .sunken : .surface, in: .tile)
                    .contentShape(.tile)
                    .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            .contextMenu {
                PlanSideMenu(side: side, model: model)
            }
        }
    }
}

/// What a side shows: that it goes with the meal above, its title, its portions and what the user said about them.
/// A part made at home says so, tells how many times its recipe is made and is not rated.
struct PlanSideLabel: View {
    let side: MealPlanEntry
    var verdict: PortionVerdict?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(side.isPart ? "Homemade: \(side.recipe.title)" : "With it: \(side.recipe.title)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(side.isCooked ? Color.inkMuted : Color.ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            amount
                .font(.caption)
                .foregroundStyle(.inkMuted)
            PortionVerdictNote(verdict: verdict)
        }
    }

    /// The portions of a side, or how many times the recipe of a part is made.
    @ViewBuilder private var amount: some View {
        if side.isPart {
            Text("\(side.batchesText()) times the recipe")
        } else {
            PortionsText(entry: side)
        }
    }
}

/// What can be done with a side: say how its portion was or remove it. Shown as the context menu of a side.
/// A part made at home can only be bought again.
struct PlanSideMenu: View {
    let side: MealPlanEntry
    let model: PlanModel

    var body: some View {
        if !side.isPart {
            PortionVerdictMenu(entry: side, model: model)
        }
        PlanSideRemoval(side: side, model: model)
    }
}

/// Takes a side off its meal, or buys the product of a part again instead of making it.
struct PlanSideRemoval: View {
    let side: MealPlanEntry
    let model: PlanModel

    var body: some View {
        Button(side.isPart ? "Rather buy" : "Delete", systemImage: side.isPart ? "cart" : "trash", role: .destructive) {
            Task {
                await model.delete(side)
            }
        }
    }
}
