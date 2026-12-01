//
//  AudioSessionActivator.swift
//  Natyarambha
//
//  Configures and activates the shared audio session without blocking the
//  main thread. Activation can take a while (it may wait on other apps'
//  audio), so it uses the asynchronous `activate()` API.
//

import AVFoundation

nonisolated enum AudioSessionActivator {
    /// Sets the category, then activates the session in the background.
    static func activate(_ category: AVAudioSession.Category,
                         mode: AVAudioSession.Mode = .default,
                         options: AVAudioSession.CategoryOptions = []) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(category, mode: mode, options: options)
        Task.detached(priority: .userInitiated) {
            _ = try? await session.activate()
        }
    }
}
