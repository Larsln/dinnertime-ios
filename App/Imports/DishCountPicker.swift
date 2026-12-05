import DinnertimeKit
import SwiftUI

/// A row with a menu to say how many dishes a video or the photos show; by default the server finds out.
struct DishCountPicker: View {
    @Binding var selection: Int?
    var title = DishCount.title

    var body: some View {
        LabeledContent {
            Picker(title, selection: $selection) {
                ForEach(DishCount.choices, id: \.self) { count in
                    Text(verbatim: DishCount.label(for: count))
                        .tag(count)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
        } label: {
            Text(verbatim: title)
        }
    }
}
