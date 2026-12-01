//
//  SignInPage.swift
//  Natyarambha
//
//  Sign in: Apple, a name and email kept on this device, or carry on as a
//  guest with the main Continue button.
//

import SwiftUI
import AuthenticationServices

struct SignInPage: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var focused: Field?

    private enum Field { case name, email }

    var body: some View {
        OnboardingPage(
            eyebrow: "Your account",
            title: viewModel.accounts.isSignedIn ? "You're signed in." : "Save your journey.",
            message: viewModel.accounts.isSignedIn
                ? "Welcome, \(viewModel.accounts.account?.name.isEmpty == false ? viewModel.accounts.account!.name : "dancer"). Your progress is kept with your account on this device."
                : "Sign in to keep your bells, adornments and recordings with you. Or continue as a guest and sign in later from Settings."
        ) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Color(r: 255, g: 217, b: 140, a: 0.25), .clear],
                                         center: .center, startRadius: 0, endRadius: 110))
                    .frame(width: 220, height: 220)
                BellImage()
                    .scaledToFit()
                    .frame(width: 92, height: 109)
                    .shadow(color: Color(r: 240, g: 170, b: 60, a: 0.45), radius: 24)
                if viewModel.accounts.isSignedIn {
                    AppIcon(kind: .tick, size: 22, color: palette.on, lineWidth: 3)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(palette.acc))
                        .offset(x: 42, y: 40)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(height: 190)
        } extra: {
            VStack(spacing: 12) {
                if let account = viewModel.accounts.account, account.provider != .guest {
                    signedInCard(account)
                } else {
                    SignInWithAppleButton(.signIn, onRequest: viewModel.prepareAppleRequest, onCompletion: viewModel.handleApple)
                        .signInWithAppleButtonStyle(.white)
                        .frame(height: 52)
                        .clipShape(Capsule())

                    if viewModel.isEmailFormShown {
                        emailForm
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    } else {
                        Button {
                            withAnimation(.easeOut(duration: 0.25)) { viewModel.isEmailFormShown = true }
                            focused = .name
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "envelope")
                                Text("Continue with email")
                            }
                            .cssFont(17, .semibold)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Capsule().fill(palette.glass).overlay(Capsule().stroke(palette.glassLine, lineWidth: 1)))
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                }

                if let message = viewModel.signInMessage {
                    Text(message)
                        .font(.system(size: 14))
                        .foregroundStyle(Color(hex: 0xFF9F8A))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }

                Text("No account details leave this device.")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.tx2)
                    .padding(.top, 2)
            }
            .animation(.easeOut(duration: 0.25), value: viewModel.accounts.account)
        }
        .onTapGesture { focused = nil }
    }

    private var emailForm: some View {
        VStack(spacing: 10) {
            field("Your name", text: $viewModel.emailName, field: .name)
                .textContentType(.name)
                .submitLabel(.next)
                .onSubmit { focused = .email }
            field("Email", text: $viewModel.emailAddress, field: .email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { viewModel.signInWithEmail() }
            PrimaryButton("Sign in") { viewModel.signInWithEmail() }
                .opacity(viewModel.canSignInWithEmail ? 1 : 0.45)
        }
    }

    private func field(_ prompt: String, text: Binding<String>, field: Field) -> some View {
        TextField("", text: text, prompt: Text(prompt).foregroundStyle(palette.tx2))
            .focused($focused, equals: field)
            .font(.system(size: 17))
            .foregroundStyle(.white)
            .tint(palette.acc)
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(palette.glass)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(focused == field ? palette.acc : palette.glassLine, lineWidth: 1))
            )
    }

    private func signedInCard(_ account: UserAccount) -> some View {
        HStack(spacing: 12) {
            IconBadge(kind: .person)
            VStack(alignment: .leading, spacing: 1) {
                Text(account.name.isEmpty ? "Signed in" : account.name).cssFont(17, .semibold).foregroundStyle(.white)
                Text(account.email ?? account.providerLabel).font(.system(size: 13)).foregroundStyle(palette.tx2)
            }
            Spacer(minLength: 0)
            Button("Change") { viewModel.accounts.signOut() }
                .cssFont(15, .semibold)
                .foregroundStyle(palette.acc)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 18).fill(palette.card))
    }
}
