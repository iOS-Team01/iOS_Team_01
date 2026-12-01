//
//  LoopingVideoView.swift
//  Natyarambha
//
//  Plays a video on a loop with no controls, filling its frame. Used to
//  replay a take while the learner decides whether to keep it.
//

import SwiftUI
import AVFoundation
import UIKit

struct LoopingVideoView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.play(url)
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        view.play(url)
    }

    static func dismantleUIView(_ view: PlayerView, coordinator: ()) {
        view.stop()
    }

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }

        private var player: AVQueuePlayer?
        private var looper: AVPlayerLooper?
        private var current: URL?

        func play(_ url: URL) {
            guard url != current else { return }
            current = url
            let queue = AVQueuePlayer()
            looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
            player = queue
            (layer as? AVPlayerLayer)?.player = queue
            (layer as? AVPlayerLayer)?.videoGravity = .resizeAspectFill
            queue.play()
        }

        func stop() {
            player?.pause()
            looper = nil
            player = nil
        }
    }
}
