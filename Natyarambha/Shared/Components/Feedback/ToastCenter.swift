//
//  ToastCenter.swift
//  Natyarambha
//
//  App-wide toast (#toast): a message with an optional Undo, auto-hidden
//  after four seconds.
//

import SwiftUI
import Observation

@Observable
final class ToastCenter {
    private(set) var message = ""
    private(set) var isVisible = false
    private(set) var undo: (() -> Void)?
    private(set) var actionTitle = "Undo"
    private var hideTask: Task<Void, Never>?

    func show(_ message: String, actionTitle: String = "Undo", undo: (() -> Void)? = nil) {
        self.message = message
        self.actionTitle = actionTitle
        self.undo = undo
        withAnimation(.easeInOut(duration: 0.3)) { isVisible = true }
        hideTask?.cancel()
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }

    func hide() {
        hideTask?.cancel()
        withAnimation(.easeInOut(duration: 0.3)) { isVisible = false }
    }

    func performUndo() {
        let action = undo
        hide()
        action?()
    }
}

struct ToastHost: View {
    @Environment(ToastCenter.self) private var toasts
    @Environment(\.palette) private var palette

    var body: some View {
        HStack {
            Text(toasts.message)
                .font(.system(size: 15))
                .foregroundStyle(.white)
            Spacer(minLength: 8)
            if toasts.undo != nil {
                Button(toasts.actionTitle) { toasts.performUndo() }
                    .cssFont(15, .semibold)
                    .foregroundStyle(palette.acc)
                    .frame(minHeight: 44)
                    .padding(.horizontal, 12)
            }
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .padding(.vertical, 4)
        .frame(minHeight: 52)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(r: 58, g: 54, b: 55, a: 0.94))
                .shadow(color: .black.opacity(0.4), radius: 15, y: 10)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 86)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .opacity(toasts.isVisible ? 1 : 0)
        .offset(y: toasts.isVisible ? 0 : 12)
        .allowsHitTesting(toasts.isVisible)
    }
}
