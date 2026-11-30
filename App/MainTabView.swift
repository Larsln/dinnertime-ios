import SwiftUI

/// The areas of the app for a signed-in user.
struct MainTabView: View {
    /// The tabs, so that one area can switch to another.
    private enum Area: Hashable {
        case recipes, plan, shopping, pantry, review
    }

    let session: AppSession

    @State private var area = Area.recipes
    @State private var router = ImportRouter.shared
    @State private var mealChecks = MealCheckRouter.shared
    @State private var realtime: RealtimeClient
    @State private var household: HouseholdStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(OfflineCoordinator.self) private var offline

    init(session: AppSession) {
        self.session = session
        _realtime = State(initialValue: RealtimeClient(session: session))
        _household = State(initialValue: HouseholdStore(session: session))
    }
    @State private var weekSelection = WeekSelection()

    var body: some View {
        Group {
            if offline.hasSynced {
                tabs
            } else {
                FirstSyncView()
            }
        }
        .task(id: scenePhase == .active) {
            if scenePhase == .active {
                offline.refreshSoon()
                await realtime.run()
            }
        }
        .task(id: scenePhase == .active) {
            if scenePhase == .active {
                await offline.keepFresh()
            }
        }
        .alert("Not saved", isPresented: rejectionIsPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verbatim: offline.rejectionMessage ?? "")
        }
    }

    private var tabs: some View {
        TabView(selection: $area) {
            Tab("Recipes", systemImage: "book", value: Area.recipes) {
                RecipeListView(session: session)
            }
            Tab("Plan", systemImage: "calendar", value: Area.plan) {
                PlanView(session: session, selection: weekSelection) {
                    area = .shopping
                }
            }
            Tab("Shopping", systemImage: "cart", value: Area.shopping) {
                ShoppingView(session: session, selection: weekSelection)
            }
            Tab("Pantry", systemImage: "refrigerator", value: Area.pantry) {
                PantryView(session: session)
            }
            Tab("Products", systemImage: "carrot", value: Area.review) {
                ReviewView(session: session)
            }
        }
        .overlay(alignment: .bottom) {
            OfflineIndicator()
                .padding(.bottom, sizeClass == .regular ? 16 : 58)
        }
        .environment(household)
        .task(id: offline.syncCount) {
            await household.load()
        }
        .onChange(of: router.destination, initial: true) { _, destination in
            if destination != nil {
                area = .recipes
            }
        }
        .onChange(of: mealChecks.request, initial: true) { _, request in
            if request != nil {
                area = .recipes
            }
        }
        .keepsMealChecksScheduled(session: session)
    }

    private var rejectionIsPresented: Binding<Bool> {
        Binding(
            get: { offline.rejectionMessage != nil },
            set: { if !$0 { offline.rejectionMessage = nil } }
        )
    }
}
