import DinnertimeKit
import Observation

/// What was checked off while a planned meal is cooked, and the step that ends it.
///
/// The lines checked off are kept for as long as the app runs, so that they survive switching between the dish
/// and its sides or leaving the recipe for a moment. Nothing reaches the pantry before the meal is ended.
@MainActor
@Observable
final class CookingSession: ErrorReporting {
    private static var running: [Int: CookingSession] = [:]

    /// The plan entry of the dish.
    let meal: MealPlanEntry
    var uses: [Int: IngredientUse] = [:]
    var errorMessage: String?
    /// The lines with a product that were not checked off, while the user is asked about them.
    var openLines: [Ingredient]?
    /// Whether the user was asked about open lines before the meal was booked.
    private(set) var wasAsked = false
    private(set) var isCooked: Bool
    private(set) var isWorking = false

    private let session: AppSession
    private let recipeIDs: [Int]
    private var lines: [Ingredient] = []
    /// The pantry as it was when cooking began, to tell where a line meets stock in another measure.
    private var stock: [PantryItem] = []

    private init(session: AppSession, planned: PlannedRecipe) {
        self.session = session
        meal = planned.meal
        isCooked = planned.meal.isCooked
        recipeIDs = planned.courses.isEmpty ? [planned.recipe.id] : planned.courses.map(\.recipe.id)
    }

    /// The session of the meal a planned recipe belongs to; the same one for the dish and its sides.
    static func of(_ planned: PlannedRecipe, session: AppSession) -> CookingSession {
        if let known = running[planned.meal.id], !planned.meal.isCooked {
            return known
        }
        let fresh = CookingSession(session: session, planned: planned)
        running[planned.meal.id] = fresh
        Task {
            await fresh.loadStock()
        }
        return fresh
    }

    /// What is at home of the product of a line in the measure the line does not count in, such as weighed
    /// potatoes for a line in pieces; `nil` where there is none.
    func otherStock(of ingredient: Ingredient) -> (amount: Double, inPieces: Bool)? {
        guard let inPieces = ingredient.otherStockInPieces, let product = ingredient.product else {
            return nil
        }
        let amount = stock.filter { $0.product.id == product.id && $0.inPieces == inPieces }.reduce(0) { $0 + $1.amount }
        return amount > 0 ? (amount, inPieces) : nil
    }

    private func loadStock() async {
        stock = (try? await session.send(PantryEndpoints.list)) ?? []
    }

    /// Checks a line off as the recipe says, or unchecks it.
    func toggle(_ ingredient: Ingredient) {
        uses[ingredient.id] = uses[ingredient.id] == nil ? .recipe : nil
    }

    /// Says that a staple runs low or is out, which puts it on the shopping list, and checks its line off.
    func report(_ level: StockLevel, of ingredient: Ingredient) async {
        guard let product = ingredient.product else {
            return
        }
        uses[ingredient.id] = .recipe
        await attempt {
            _ = try await session.send(ProductEndpoints.setStockLevel(level, id: product.id))
        }
    }

    /// Ends cooking: books at once when every line with a product is checked off, and asks about the others first.
    func finish() async {
        isWorking = true
        defer { isWorking = false }
        await attempt {
            var loaded: [Ingredient] = []
            for id in recipeIDs {
                loaded += try await session.send(RecipeEndpoints.detail(id: id)).ingredients.filter { $0.product != nil }
            }
            lines = loaded
        }
        let open = lines.filter { uses[$0.id] == nil }
        if errorMessage != nil {
            return
        }
        if open.isEmpty {
            _ = await book()
        } else {
            wasAsked = true
            openLines = open
        }
    }

    /// Marks the meal as cooked with what was really used; lines in `skipped` were not used at all.
    func book(skipped: Set<Int> = []) async -> Bool {
        isWorking = true
        defer { isWorking = false }
        let succeeded = await attempt {
            _ = try await session.send(MealPlanEndpoints.setCooked(true, id: meal.id, used: lines.usedLines(uses: uses, skipped: skipped)))
        }
        if succeeded {
            isCooked = true
            openLines = nil
            Self.running[meal.id] = nil
        }
        return succeeded
    }
}
