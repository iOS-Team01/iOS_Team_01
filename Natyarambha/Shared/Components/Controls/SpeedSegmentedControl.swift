//
//  SpeedSegmentedControl.swift
//  Natyarambha
//
//  The prototype's `.seg` control with a sliding, springy thumb.
//

import SwiftUI

struct SpeedSegmentedControl: View {
    @Environment(\.palette) private var palette
    let options: [String]
    @Binding var selection: Int
    var buttonHeight: CGFloat = 34
    var fontSize: CGFloat = 14
    var onChange: (() -> Void)?

    var body: some View {
        GeometryReader { geo in
            let w = (geo.size.width - 6) / CGFloat(options.count)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 9)
                    .fill(palette.segmentThumb)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(Color.white.opacity(0.28), lineWidth: 0.5)
                            .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .init(x: 0.5, y: 0.2)))
                    )
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
                    .frame(width: w, height: buttonHeight)
                    .offset(x: 3 + CGFloat(selection) * w)
                    .animation(.timingCurve(0.3, 1.3, 0.5, 1, duration: 0.4), value: selection)

                HStack(spacing: 0) {
                    ForEach(options.indices, id: \.self) { i in
                        Button {
                            selection = i
                            onChange?()
                        } label: {
                            Text(options[i])
                                .font(.system(size: fontSize, weight: i == selection ? .semibold : .regular))
                                .foregroundStyle(i == selection ? palette.segmentSelectedText : palette.tx2)
                                .frame(width: w, height: buttonHeight)
                                .contentShape(Rectangle())
                                .animation(.easeOut(duration: 0.2), value: selection)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 3)
            }
            .frame(height: buttonHeight + 6)
        }
        .frame(height: buttonHeight + 6)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.09)))
    }
}
