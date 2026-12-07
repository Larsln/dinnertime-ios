import DinnertimeKit
import Observation

/// Loads the pantry and applies changes to it.
@MainActor
@Observable
final class PantryModel: ErrorReporting {
    var errorMessage: String?
    private(set) var items: [PantryItem] = []
    /// Leftovers nothing is planned for, with dishes that use them; empty where the server cannot be asked.
    private(set) var rests = PantryRests()
    /// The staples with how much there is of each; empty where the server cannot be asked.
    private(set) var staples: [Product] = []
    private(set) var hasLoaded = false

    private let session: AppSession

    init(session: AppSession) {
        self.session = session
    }

    /// Loads all items, soonest expiry first.
    func load() async {
        await attempt {
            items = try await session.send(PantryEndpoints.list)
            hasLoaded = true
        }
        rests = (try? await session.send(PantryEndpoints.rests)) ?? PantryRests()
        staples = (try? await session.send(PantryEndpoints.staples)) ?? staples
    }

    /// Adds an amount of a product; returns whether the server accepted it.
    func add(_ draft: PantryItemDraft) async -> Bool {
        guard let amount = draft.amount else {
            return false
        }
        return await attempt {
            let endpoint = PantryEndpoints.create(
                productID: draft.product.id,
                amount: amount,
                inPieces: draft.unit == .piece && draft.canCountPieces,
                openedOn: draft.openedOn.map { DayDate($0) },
                expiresOn: draft.expiresOn.map { DayDate($0) }
            )
            _ = try await session.send(endpoint)
            items = try await session.send(PantryEndpoints.list)
        }
    }

    /// Changes the amount of an item; returns whether the server accepted it.
    func setAmount(_ amount: Double, of item: PantryItem) async -> Bool {
        await attempt {
            let updated = try await session.send(PantryEndpoints.setAmount(amount, id: item.id))
            if let index = items.firstIndex(where: { $0.id == updated.id }) {
                items[index] = updated
            }
        }
    }

    /// The items whose day has passed, which the user is asked about.
    var expired: [PantryItem] {
        let today = DayDate(.now)
        return items.filter { $0.expiresOn.map { $0 < today } ?? false }
    }

    /// The items that are not asked about.
    var kept: [PantryItem] {
        let expired = Set(expired.map(\.id))
        return items.filter { !expired.contains($0.id) }
    }

    /// Settles an expired item: it is gone, or it is still good and is asked about again in two days.
    func settle(_ item: PantryItem, isGone: Bool) async {
        if isGone {
            await delete(item)
        } else {
            await attempt {
                _ = try await session.send(PantryEndpoints.setExpiry(DayDate(.now).adding(days: 2), id: item.id))
            }
            await load()
        }
    }

    /// Says how much there is of a staple.
    func setLevel(_ level: StockLevel, of product: Product) async {
        await attempt {
            _ = try await session.send(ProductEndpoints.setStockLevel(level, id: product.id))
        }
        await load()
    }

    /// Removes an item.
    func delete(_ item: PantryItem) async {
        await attempt {
            try await session.send(PantryEndpoints.delete(id: item.id))
            items.removeAll { $0.id == item.id }
        }
    }
}
