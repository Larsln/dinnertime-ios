import DinnertimeKit
import SwiftUI

/// Tells what happens to a meal that was not cooked: it moves alone to another day, the whole plan moves by a day, or the meal falls out.
struct MealNotCookedSheet: View {
    let model: TodayModel
    let entry: MealPlanEntry

    @State private var isSaving = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            PaperForm {
                MealPostponeSection(model: model, entry: entry) { day in
                    run {
                        await model.move(entry, to: day)
                    }
                }
                Section {
                    Button("Move the whole plan by one day", systemImage: "arrow.right.to.line") {
                        run(model.shiftPlan)
                    }
                } footer: {
                    Text("Everything not cooked yet moves to the next day.")
                }
                Section {
                    Button("Skip this dish", systemImage: "xmark.circle") {
                        run {
                            await model.skip(entry)
                        }
                    }
                } footer: {
                    Text("Ingredients already bought stay in the pantry.")
                }
            }
            .disabled(isSaving)
            .navigationTitle(Text(verbatim: entry.recipe.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .errorAlert($model.errorMessage)
        }
        .presentationDetents([.large])
    }

    private func run(_ change: @escaping () async -> Bool) {
        isSaving = true
        Task {
            if await change() {
                dismiss()
            }
            isSaving = false
        }
    }
}
