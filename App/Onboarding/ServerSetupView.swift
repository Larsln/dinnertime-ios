import DinnertimeKit
import SwiftUI

/// First screen of the app: asks which server the household uses.
struct ServerSetupView: View {
    @State private var model: ServerSetupModel

    init(session: AppSession) {
        _model = State(initialValue: ServerSetupModel(session: session))
    }

    var body: some View {
        OnboardingScreen(title: AppConfiguration.displayName, subtitle: String(localized: "Connect to the server of your household.")) {
            VStack(spacing: 10) {
                TextField("Server address", text: $model.address, prompt: Text(verbatim: "https://meals.example.org"))
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .onSubmit(connect)
                    .accessibilityIdentifier("server-address")
                    .entryField()
                OnboardingButton(title: "Connect", isWorking: model.isConnecting, action: connect)
                    .disabled(!model.canConnect)
                    .padding(.top, 6)
            }
            Text("Enter the address of the server your household runs. Addresses outside your home network need HTTPS.")
                .font(.footnote)
                .foregroundStyle(.inkMuted)
                .multilineTextAlignment(.center)
        }
        .errorAlert($model.errorMessage)
    }

    private func connect() {
        Task {
            await model.connect()
        }
    }
}
