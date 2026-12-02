import AuthenticationServices
import DinnertimeKit
import SwiftUI

/// Sign-in to the server that was chosen during setup, with what that server offers: username and
/// password, its provider, or both.
struct SignInView: View {
    @State private var model: SignInModel
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    init(session: AppSession, connection: ServerConnection) {
        _model = State(initialValue: SignInModel(session: session, connection: connection))
    }

    var body: some View {
        OnboardingScreen(title: info.name, subtitle: model.connection.url.host() ?? model.connection.url.absoluteString) {
            if info.offersPassword {
                passwordForm
            }
            if let provider = info.oidcProvider {
                if info.offersPassword {
                    divider
                }
                OnboardingButton(
                    title: provider.name.map { "Sign in with \($0)" } ?? "Sign in with single sign-on",
                    systemImage: "person.badge.key.fill",
                    isProminent: !info.offersPassword,
                    isWorking: model.isSigningIn && !info.offersPassword
                ) {
                    signIn(at: provider)
                }
                .disabled(model.isSigningIn)
                .accessibilityIdentifier("sign-in-provider")
            }
            Button("Use a different server", action: model.changeServer)
                .font(.subheadline)
        }
        .errorAlert($model.errorMessage)
    }

    private var info: ServerInfo {
        model.connection.info
    }

    private var passwordForm: some View {
        VStack(spacing: 10) {
            TextField("Username", text: $model.username)
                .accessibilityIdentifier("username")
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .entryField()
            SecureField("Password", text: $model.password)
                .accessibilityIdentifier("password")
                .textContentType(.password)
                .submitLabel(.go)
                .onSubmit(signIn)
                .entryField()
            OnboardingButton(title: "Sign in", isWorking: model.isSigningIn, action: signIn)
                .disabled(!model.canSignIn)
                .padding(.top, 6)
        }
    }

    private var divider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(.line).frame(height: 1)
            Text("or")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.inkMuted)
            Rectangle().fill(.line).frame(height: 1)
        }
    }

    private func signIn() {
        Task {
            await model.signIn()
        }
    }

    private func signIn(at provider: OIDCConfiguration) {
        Task {
            await model.signIn(at: provider, using: webAuthenticationSession)
        }
    }
}
