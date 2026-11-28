import DinnertimeKit
import SwiftUI

/// Form that plans a recipe for a day and meal, or changes a planned one: another recipe, day or meal,
/// other people who eat, other sides, other ingredients made at home.
struct PlanEntryForm: View {
    let session: AppSession
    let onSave: (PlanEntryDraft) async -> Bool

    @State private var draft: PlanEntryDraft
    @State private var isSaving = false
    @Environment(\.dismiss) private var dismiss
    @Environment(HouseholdStore.self) private var household

    init(session: AppSession, draft: PlanEntryDraft, onSave: @escaping (PlanEntryDraft) async -> Bool) {
        self.session = session
        self.onSave = onSave
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            PaperForm {
                DatePicker("Day", selection: $draft.date, displayedComponents: .date)
                Picker("Meal", selection: $draft.meal) {
                    ForEach(MealType.allCases, id: \.self) { meal in
                        Text(verbatim: meal.label)
                    }
                }
                NavigationLink {
                    RecipePickerView(session: session, onSelect: select)
                } label: {
                    LabeledContent("Recipe", value: draft.recipe?.title ?? String(localized: "Choose"))
                }
                PlanSidesSection(session: session, draft: $draft)
                PlanPartsSection(session: session, draft: $draft)
                PlanEatersSection(draft: $draft, members: household.members)
            }
            .navigationTitle(draft.isChange ? "Change dish" : "Plan a meal")
            .navigationBarTitleDisplayMode(.inline)
            .sheetToolbar(confirm: draft.isChange ? "Save" : "Add", isEnabled: draft.isComplete && !isSaving, onCancel: { dismiss() }, onConfirm: save)
        }
    }

    private func select(_ recipe: RecipeSummary) {
        draft.choose(recipe)
    }

    private func save() {
        isSaving = true
        Task {
            if await onSave(draft) {
                dismiss()
            }
            isSaving = false
        }
    }
}
