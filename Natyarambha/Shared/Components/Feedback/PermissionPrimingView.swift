//
//  PermissionPrimingView.swift
//  Natyarambha
//
//  "Allow camera access?" priming dialog shown before the system prompt.
//

import SwiftUI

struct PermissionPrimingView: View {
    let title: String
    let message: String
    let allowTitle: String
    let onAllow: () -> Void
    let onDeny: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
            VStack(spacing: 12) {
                Text(title)
                    .cssFont(19, .bold)
                    .foregroundStyle(.white)
                Text(message)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.7))
                    .cssLineHeight(1.4, fontSize: 15)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                PrimaryButton(allowTitle, height: 48, action: onAllow)
                Button(action: onDeny) {
                    Text("Not now")
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
            }
            .padding(EdgeInsets(top: 22, leading: 20, bottom: 16, trailing: 20))
            .frame(width: 290)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(r: 44, g: 40, b: 41, a: 0.82))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .shadow(color: .black.opacity(0.5), radius: 25, y: 20)
            )
        }
    }
}
