import DinnertimeKit

/// A planned meal the user answers about, and how.
struct MealCheckPresentation: Identifiable, Hashable {
    /// The two ways to answer.
    enum Kind: Hashable {
        case rate, notCooked
    }

    let entry: MealPlanEntry
    let kind: Kind

    var id: String {
        "\(entry.id)-\(kind)"
    }
}
