//
//  LocalVideoStore.swift
//  Natyarambha
//
//  Bundled demonstration clips and practice audio live in the asset catalog
//  as data assets. AVFoundation needs file URLs, so each one is written once
//  to Caches and reused from there.
//

import Foundation
import UIKit

nonisolated enum LocalVideoStore {
    /// File URL for the data asset `name`, or nil if the asset is missing.
    static func url(forAsset name: String) -> URL? {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DemoVideos", isDirectory: true)
        for ext in ["mov", "mp4"] {
            let existing = folder.appendingPathComponent("\(name).\(ext)")
            if FileManager.default.fileExists(atPath: existing.path) { return existing }
        }

        guard let data = NSDataAsset(name: name)?.data else { return nil }
        let url = folder.appendingPathComponent("\(name).\(fileExtension(for: data))")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    /// File URL for a bundled audio data asset (MP3 or M4A).
    static func url(forAudioAsset name: String) -> URL? {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PracticeAudio", isDirectory: true)
        for ext in ["mp3", "m4a"] {
            let existing = folder.appendingPathComponent("\(name).\(ext)")
            if FileManager.default.fileExists(atPath: existing.path) { return existing }
        }
        guard let data = NSDataAsset(name: name)?.data else { return nil }
        // MP3 starts with an ID3 tag or an MPEG frame sync; anything else is AAC in MP4.
        let isMP3 = data.starts(with: Data("ID3".utf8)) || (data.count > 1 && data[0] == 0xFF && data[1] & 0xE0 == 0xE0)
        let url = folder.appendingPathComponent("\(name).\(isMP3 ? "mp3" : "m4a")")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    /// QuickTime files carry the "qt  " brand in their `ftyp` box; others are MP4.
    private static func fileExtension(for data: Data) -> String {
        guard data.count >= 12 else { return "mp4" }
        let brand = String(decoding: data[8..<12], as: UTF8.self)
        return brand == "qt  " ? "mov" : "mp4"
    }
}
