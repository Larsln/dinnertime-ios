/// A side offered with a proposal and whether the user wants it served.
struct SideChoice: Sendable {
    let recipe: RecipeSummary
    var isServed = true
}

/// The sides the planner proposes with its recipes.
extension ProposalBoard {
    /// The side offered with the proposal for `slot`, served or not.
    public func side(for slot: MealSlot) -> RecipeSummary? {
        sides[slot]?.recipe
    }

    /// Whether the side offered for `slot` is saved with the meal.
    public func servesSide(for slot: MealSlot) -> Bool {
        sides[slot]?.isServed ?? false
    }

    /// Declines the side offered for `slot` or takes it again.
    public mutating func toggleSide(for slot: MealSlot) {
        sides[slot]?.isServed.toggle()
    }

    /// Takes over the sides of new proposals before these replace the shown ones.
    ///
    /// A slot that keeps its recipe keeps its side and whether it is served; any other slot gets the side it is
    /// offered now. The sides of slots without a new proposal stay only when `keepingOthers` says so.
    mutating func takeSides(of incoming: [MealProposal], keepingOthers: Bool) {
        var kept = keepingOthers ? sides : [:]
        for proposal in incoming {
            let shown = proposals.first { $0.slot == proposal.slot }
            if shown?.recipe.id == proposal.recipe.id, let choice = sides[proposal.slot] {
                kept[proposal.slot] = choice
            } else {
                kept[proposal.slot] = proposal.side.map { SideChoice(recipe: $0) }
            }
        }
        sides = kept
    }
}
