import CoreTransferable
import DinnertimeKit
import SwiftUI
import UniformTypeIdentifiers

/// A planned meal on its way to another day while it is dragged.
struct PlanEntryDrag: Codable, Transferable {
    let entryID: Int

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .planEntry)
    }
}

extension UTType {
    /// A planned meal dragged within the app, declared in the Info.plist under the bundle identifier.
    static let planEntry = UTType(exportedAs: "\(Bundle.main.bundleIdentifier ?? "dinnertime").plan-entry")
}

/// Lets a meal be picked up by pressing it and dragged onto another day.
private struct PlanEntryDragSource: ViewModifier {
    let entry: MealPlanEntry

    func body(content: Content) -> some View {
        content.draggable(PlanEntryDrag(entryID: entry.id)) {
            Text(verbatim: entry.recipe.title)
                .font(.headline)
                .foregroundStyle(.ink)
                .lineLimit(2)
                .padding(12)
                .frame(maxWidth: 240, alignment: .leading)
                .surface(.surface, in: .tile)
        }
    }
}

/// Moves the meals dropped on a view to its day and reports whether one hovers over it.
private struct PlanDayDropTarget: ViewModifier {
    let day: DayDate
    let model: PlanModel
    let onTargeted: (Bool) -> Void

    func body(content: Content) -> some View {
        content.dropDestination(for: PlanEntryDrag.self) { drags, _ in
            guard let entry = drags.first.flatMap({ model.meal(withID: $0.entryID) }), entry.date != day else {
                return false
            }
            Task {
                await model.move(entry, to: day)
            }
            return true
        } isTargeted: { isTargeted in
            onTargeted(isTargeted)
        }
    }
}

extension View {
    /// Makes the view the handle by which `entry` is dragged to another day.
    func dragsPlanEntry(_ entry: MealPlanEntry) -> some View {
        modifier(PlanEntryDragSource(entry: entry))
    }

    /// Accepts dragged meals for `day`; `onTargeted` hears when one starts or stops hovering over the view.
    func acceptsPlanEntries(on day: DayDate, model: PlanModel, onTargeted: @escaping (Bool) -> Void) -> some View {
        modifier(PlanDayDropTarget(day: day, model: model, onTargeted: onTargeted))
    }
}
