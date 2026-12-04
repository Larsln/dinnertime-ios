import DinnertimeKit
import SwiftUI

/// Rates a meal that was eaten: stars for its recipe and how the portion was. Saving marks it as cooked, which
/// takes its ingredients out of the pantry as the recipe says unless that was said while cooking.
struct MealRatingSheet: View {
    let model: TodayModel
    let entry: MealPlanEntry

    @State private var rating: Int?
    @State private var verdict: PortionVerdict?
    @State private var isSaving = false
    @Environment(\.dismiss) private var dismiss

    init(model: TodayModel, entry: MealPlanEntry) {
        self.model = model
        self.entry = entry
        _rating = State(initialValue: entry.recipe.rating)
        _verdict = State(initialValue: entry.verdict(of: model.session.user?.id))
    }

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            PaperForm {
                Section {
                    StarRatingControl(rating: rating) { points in
                        rating = points
                    }
                    .frame(maxWidth: .infinity)
                } header: {
                    Text(verbatim: entry.recipe.title)
                }
                Section("Portion") {
                    Picker("Portion", selection: $verdict) {
                        Text("No answer").tag(PortionVerdict?.none)
                        ForEach(PortionVerdict.allCases, id: \.self) { verdict in
                            Text(verbatim: verdict.label).tag(PortionVerdict?.some(verdict))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
            .navigationTitle("How was the meal?")
            .navigationBarTitleDisplayMode(.inline)
            .sheetToolbar(confirm: "Save", isEnabled: !isSaving, onCancel: { dismiss() }, onConfirm: save)
            .errorAlert($model.errorMessage)
        }
    }

    private func save() {
        isSaving = true
        Task {
            if await model.confirm(entry, rating: rating, verdict: verdict) {
                dismiss()
            }
            isSaving = false
        }
    }
}
