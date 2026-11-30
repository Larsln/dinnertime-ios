import DinnertimeKit
import SwiftUI

/// One day of the plan: its marker at the left and its meals as cards, or a dashed row that plans one when nothing is planned.
///
/// Pressing a meal offers to change, move or remove it, and dragging it from there onto another day moves it.
/// The sides of a meal follow it as small rows.
struct PlanDaySection: View {
    private static let columnSpacing: CGFloat = 12
    /// Stands for the row of a day without meals among the rows a meal can hover over.
    private static let emptyRowID = 0

    let day: DayDate
    let model: PlanModel
    let onAdd: () -> Void
    let onEdit: (MealPlanEntry) -> Void
    /// Opens the side picker for a meal.
    let onAddSide: (MealPlanEntry) -> Void

    /// The rows of the day a dragged meal hovers over.
    @State private var targetedRows: Set<Int> = []

    var body: some View {
        let entries = model.entries(on: day)
        Section {
            if entries.isEmpty {
                HStack(alignment: .top, spacing: Self.columnSpacing) {
                    PlanDayMarker(day: day, onAdd: nil, isTargeted: isTargeted)
                    emptyRow
                }
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: CardRowMetrics.gap, leading: CardRowMetrics.margin, bottom: CardRowMetrics.gap, trailing: CardRowMetrics.margin))
                .listRowBackground(Color.clear)
                .acceptsPlanEntries(on: day, model: model) { target(Self.emptyRowID, $0) }
                .id(day)
            }
            ForEach(entries) { entry in
                NavigationLink(value: model.plannedRecipe(entry)) {
                    HStack(alignment: .center, spacing: Self.columnSpacing) {
                        if entry.id == entries.first?.id {
                            PlanDayMarker(day: day, onAdd: onAdd, isTargeted: isTargeted)
                        } else {
                            Color.clear
                                .frame(width: PlanDayMarker.width, height: 1)
                        }
                        PlanEntryRow(entry: entry, reasons: model.reasons[entry.id] ?? [], verdict: model.ownVerdict(on: entry))
                            .padding(.leading, CardRowMetrics.padding)
                    }
                }
                .cardRow(entry.isCooked ? .sunken : .surface, shape: .tile, leading: PlanDayMarker.width + Self.columnSpacing)
                .modifier(DayAnchor(day: entry.id == entries.first?.id ? day : nil))
                .dragsPlanEntry(entry)
                .acceptsPlanEntries(on: day, model: model) { target(entry.id, $0) }
                .contextMenu {
                    PlanEntryMenu(entry: entry, model: model) {
                        onEdit(entry)
                    } onAddSide: {
                        onAddSide(entry)
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        Task {
                            await model.delete(entry)
                        }
                    }
                }
                .swipeActions(edge: .leading) {
                    Button(entry.isCooked ? "Not cooked" : "Cooked", systemImage: entry.isCooked ? "arrow.uturn.backward" : "checkmark") {
                        Task {
                            await model.toggleCooked(entry)
                        }
                    }
                    .tint(.herb)
                }
                PlanSideRows(entry: entry, model: model)
            }
        }
        .sensoryFeedback(.selection, trigger: isTargeted)
    }

    /// Whether a dragged meal hovers over one of the rows of the day.
    private var isTargeted: Bool {
        !targetedRows.isEmpty
    }

    /// Notes that a dragged meal started or stopped hovering over a row.
    private func target(_ row: Int, _ isTargeted: Bool) {
        if isTargeted {
            targetedRows.insert(row)
        } else {
            targetedRows.remove(row)
        }
    }

    /// The row of a day without meals: a dashed outline that plans one.
    private var emptyRow: some View {
        Button(action: onAdd) {
            Label("Plan a meal", systemImage: "plus")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.inkMuted)
                .frame(maxWidth: .infinity, minHeight: 52)
                .overlay {
                    RoundedRectangle.tile
                        .strokeBorder(isTargeted ? Color.accentDeep : Color.inkMuted.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                }
                .contentShape(.tile)
        }
        .buttonStyle(.borderless)
    }
}

/// Marks the first row of a day, so that the list can scroll to the day.
private struct DayAnchor: ViewModifier {
    let day: DayDate?

    func body(content: Content) -> some View {
        if let day {
            content.id(day)
        } else {
            content
        }
    }
}
