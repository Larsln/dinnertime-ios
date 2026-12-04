import DinnertimeKit
import SwiftUI

/// Asks once about the ingredients that were not checked off while cooking: each counts as used the way the
/// recipe says, unless it is switched off and stays in the pantry.
struct CookingOpenLinesSheet: View {
    @Bindable var cooking: CookingSession

    @State private var skipped: Set<Int> = []
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PaperForm {
                Section {
                    ForEach(cooking.openLines ?? []) { line in
                        Toggle(isOn: isUsed(line)) {
                            Text(verbatim: line.product?.name ?? "")
                            Text(skipped.contains(line.id) ? "Not used" : "As the recipe says")
                        }
                        .tint(.herb)
                    }
                } footer: {
                    Text("Which of these did you use? What is switched off stays in the pantry.")
                }
            }
            .navigationTitle("Not checked off")
            .navigationBarTitleDisplayMode(.inline)
            .sheetToolbar(confirm: "Take from pantry", isEnabled: !cooking.isWorking, onCancel: { dismiss() }, onConfirm: book)
            .errorAlert($cooking.errorMessage)
        }
        .presentationDetents([.medium, .large])
    }

    private func isUsed(_ line: Ingredient) -> Binding<Bool> {
        Binding(
            get: { !skipped.contains(line.id) },
            set: { isUsed in
                if isUsed {
                    skipped.remove(line.id)
                } else {
                    skipped.insert(line.id)
                }
            }
        )
    }

    private func book() {
        Task {
            _ = await cooking.book(skipped: skipped)
        }
    }
}
