import DinnertimeKit
import SwiftUI

/// Picks the day a single meal moves to. Ingredients that no longer keep until that day are named as a
/// hint; the meal can be moved all the same.
struct MealPostponeSection: View {
    let model: TodayModel
    let entry: MealPlanEntry
    let onMove: (DayDate) -> Void

    @State private var date: Date
    @State private var spoiled: [SpoiledProduct] = []

    init(model: TodayModel, entry: MealPlanEntry, onMove: @escaping (DayDate) -> Void) {
        self.model = model
        self.entry = entry
        self.onMove = onMove
        _date = State(initialValue: entry.date.adding(days: 1).date())
    }

    var body: some View {
        Section {
            DatePicker("Move only this dish to", selection: $date, in: entry.date.adding(days: 1).date()..., displayedComponents: .date)
            if !spoiled.isEmpty {
                hint
            }
            Button(spoiled.isEmpty ? "Move the dish" : "Move anyway", systemImage: "calendar.badge.clock") {
                onMove(DayDate(date))
            }
        } footer: {
            Text("The other dishes stay where they are.")
        }
        .task(id: date) {
            spoiled = await model.spoilage(of: entry, on: DayDate(date))
        }
    }

    private var hint: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("These will not keep until then:", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold))
            ForEach(spoiled) { product in
                Text("\(product.name) – keeps until \(product.expiresOn.date().formatted(.dateTime.weekday().day().month(.defaultDigits)))")
                    .font(.subheadline)
            }
        }
        .foregroundStyle(.accentDeep)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("spoilage-hint")
    }
}
