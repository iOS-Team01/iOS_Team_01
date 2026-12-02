//
//  PracticeAudioMixer.swift
//  Natyarambha
//
//  Plays a variation's practice music while recording, then mixes the
//  original track into the recorded video. The microphone track (footwork
//  and the room) is kept underneath at a lower level.
//

import AVFoundation
import Foundation

/// Plays practice music during a take and remembers when it started.
final class PracticeMusicPlayer {
    private var player: AVAudioPlayer?
    /// Seconds after the start of the take at which the music began.
    private(set) var offset: TimeInterval = 0

    let url: URL

    init(url: URL) {
        self.url = url
    }

    /// Starts from the beginning; `takeStarted` is when recording began.
    func play(takeStarted: Date) {
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return }
        p.numberOfLoops = -1
        p.prepareToPlay()
        p.play()
        player = p
        offset = max(0, Date().timeIntervalSince(takeStarted))
    }

    func stop() {
        player?.stop()
        player = nil
    }
}

nonisolated enum PracticeAudioMixer {
    /// Writes a copy of `video` with `music` laid in from `offset` seconds,
    /// looping it to the end of the take. Returns the new file, or nil if
    /// mixing failed (the caller keeps the original take then).
    static func merge(video: URL, music: URL, offset: TimeInterval, microphoneVolume: Float = 0.45) async -> URL? {
        let videoAsset = AVURLAsset(url: video)
        let musicAsset = AVURLAsset(url: music)
        guard let sourceVideo = try? await videoAsset.loadTracks(withMediaType: .video).first,
              let sourceMusic = try? await musicAsset.loadTracks(withMediaType: .audio).first,
              let takeLength = try? await videoAsset.load(.duration),
              let musicLength = try? await musicAsset.load(.duration),
              takeLength.seconds > 0, musicLength.seconds > 0 else { return nil }

        let composition = AVMutableComposition()
        let whole = CMTimeRange(start: .zero, duration: takeLength)

        // Picture, keeping its orientation and mirroring.
        guard let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
              (try? videoTrack.insertTimeRange(whole, of: sourceVideo, at: .zero)) != nil else { return nil }
        videoTrack.preferredTransform = (try? await sourceVideo.load(.preferredTransform)) ?? .identity

        var mixInputs: [AVMutableAudioMixInputParameters] = []

        // Microphone, quieter so the music leads.
        if let sourceMic = try? await videoAsset.loadTracks(withMediaType: .audio).first,
           let micTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
           (try? micTrack.insertTimeRange(whole, of: sourceMic, at: .zero)) != nil {
            let params = AVMutableAudioMixInputParameters(track: micTrack)
            params.setVolume(microphoneVolume, at: .zero)
            mixInputs.append(params)
        }

        // Music, starting where it started while recording and looping to the end.
        guard let musicTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else { return nil }
        var at = CMTime(seconds: offset, preferredTimescale: 600)
        while at < takeLength {
            let remaining = takeLength - at
            let piece = CMTimeRange(start: .zero, duration: min(musicLength, remaining))
            guard (try? musicTrack.insertTimeRange(piece, of: sourceMusic, at: at)) != nil else { break }
            at = at + piece.duration
        }
        let musicParams = AVMutableAudioMixInputParameters(track: musicTrack)
        musicParams.setVolume(1, at: .zero)
        mixInputs.append(musicParams)

        let audioMix = AVMutableAudioMix()
        audioMix.inputParameters = mixInputs

        guard let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else { return nil }
        export.audioMix = audioMix
        let output = RecordingStore.newTakeURL()
        do {
            try await export.export(to: output, as: .mov)
            return output
        } catch {
            try? FileManager.default.removeItem(at: output)
            return nil
        }
    }
}
