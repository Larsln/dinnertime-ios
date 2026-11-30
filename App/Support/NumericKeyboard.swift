import SwiftUI

extension View {
    /// Uses the keyboard of numbers and punctuation. Unlike the number pads it has a return key, which reads "Done" and ends the input.
    func numericKeyboard() -> some View {
        keyboardType(.numbersAndPunctuation)
            .submitLabel(.done)
    }
}
