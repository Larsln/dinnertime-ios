import DinnertimeKit
import SwiftUI

/// Moves between the recipes cooked for one meal: the dish, its sides and what is made at home for it.
struct MealCourseSwitcher: View {
    let courses: [MealCourse]
    let selectedID: Int
    let onSelect: (MealCourse) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("This meal")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.inkMuted)
                .padding(.horizontal, CardRowMetrics.margin)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(courses) { course in
                        FilterChip(name: name(of: course), isOn: course.id == selectedID) {
                            onSelect(course)
                        }
                    }
                }
                .padding(.horizontal, CardRowMetrics.margin)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.paper)
    }

    /// The title of a course, with what it is to the meal unless it is the dish.
    private func name(of course: MealCourse) -> String {
        switch course.role {
        case .dish:
            course.recipe.title
        case .side:
            String(localized: "Side: \(course.recipe.title)")
        case .homemade:
            String(localized: "Homemade: \(course.recipe.title)")
        }
    }
}
