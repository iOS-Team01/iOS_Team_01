//
//  AccountStore.swift
//  Natyarambha
//
//  Who is using the app. Sign in with Apple, a name and email kept on this
//  device, or a guest. There is no server yet, so nothing leaves the device;
//  when sync arrives it plugs in behind this store.
//

import Foundation
import Observation

nonisolated struct UserAccount: Codable, Equatable, Sendable {
    enum Provider: String, Codable, Sendable {
        case apple, email, guest
    }

    let provider: Provider
    /// Apple's stable user identifier, or a local id.
    let id: String
    var name: String
    var email: String?

    var providerLabel: String {
        switch provider {
        case .apple: "Signed in with Apple"
        case .email: "Signed in with email on this device"
        case .guest: "Guest"
        }
    }
}

@Observable
final class AccountStore {
    private(set) var account: UserAccount?

    private let defaults: UserDefaults
    private let key = "natyam.account.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key) {
            account = try? JSONDecoder().decode(UserAccount.self, from: data)
        }
    }

    var isSignedIn: Bool { account != nil }

    /// Apple only sends the name and email on the very first sign-in, so keep
    /// any we already had.
    func signInWithApple(userID: String, name: String?, email: String?) {
        let previous = account?.provider == .apple && account?.id == userID ? account : nil
        save(UserAccount(provider: .apple, id: userID,
                         name: name?.nonEmpty ?? previous?.name ?? "",
                         email: email?.nonEmpty ?? previous?.email))
    }

    func signInWithEmail(name: String, email: String) {
        save(UserAccount(provider: .email, id: UUID().uuidString,
                         name: name.trimmingCharacters(in: .whitespaces),
                         email: email.trimmingCharacters(in: .whitespaces).lowercased()))
    }

    func continueAsGuest() {
        save(UserAccount(provider: .guest, id: UUID().uuidString, name: "", email: nil))
    }

    func signOut() {
        account = nil
        defaults.removeObject(forKey: key)
    }

    static func isValidEmail(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard let at = t.firstIndex(of: "@"), at != t.startIndex else { return false }
        let domain = t[t.index(after: at)...]
        return domain.contains(".") && !domain.hasPrefix(".") && !domain.hasSuffix(".") && !t.contains(" ")
    }

    private func save(_ new: UserAccount) {
        account = new
        if let data = try? JSONEncoder().encode(new) { defaults.set(data, forKey: key) }
    }
}

private extension String {
    var nonEmpty: String? {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
