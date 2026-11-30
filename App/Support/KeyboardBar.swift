import UIKit

/// Lets every keyboard of the app end the input with "Done".
///
/// The return key of a field of one line reads "Done" unless the field asks for another label. A field of
/// several lines starts a new line on return, so it gets a bar with a "Done" button above its keyboard instead.
@MainActor
final class KeyboardBar: NSObject {
    static let shared = KeyboardBar()

    private static let height: CGFloat = 44

    private lazy var bar: UIToolbar = {
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: Self.height))
        let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
            self?.hideKeyboard()
        })
        done.accessibilityIdentifier = "hide-keyboard"
        bar.items = [UIBarButtonItem(systemItem: .flexibleSpace), done]
        bar.autoresizingMask = .flexibleWidth
        return bar
    }()

    /// Starts preparing every field that is edited from now on.
    func install() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(editingBegan), name: UITextField.textDidBeginEditingNotification, object: nil)
        center.addObserver(self, selector: #selector(editingBegan), name: UITextView.textDidBeginEditingNotification, object: nil)
    }

    @objc private func editingBegan(_ notification: Notification) {
        if let field = notification.object as? UITextField, field.returnKeyType == .default {
            field.returnKeyType = .done
            field.reloadInputViews()
        } else if let view = notification.object as? UITextView, view.inputAccessoryView !== bar {
            view.inputAccessoryView = bar
            view.reloadInputViews()
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
