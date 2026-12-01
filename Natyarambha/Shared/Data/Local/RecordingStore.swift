//
//  RecordingStore.swift
//  Natyarambha
//
//  Practice recordings live in Application Support/Recordings on the device
//  and are never uploaded. Attempts keep only the file name, so the files
//  survive the app container moving between launches.
//

import Foundation

nonisolated enum RecordingStore {
    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let url = base.appendingPathComponent("Recordings", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// A fresh file in tmp for the camera to write a take into.
    static func newTakeURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("take-\(UUID().uuidString).mov")
    }

    /// Moves a finished take into permanent storage and returns its file name.
    static func keep(_ take: URL) -> String? {
        let name = "\(UUID().uuidString).mov"
        do {
            try FileManager.default.moveItem(at: take, to: directory.appendingPathComponent(name))
            return name
        } catch {
            return nil
        }
    }

    /// Location of a stored recording, or nil if the file is gone.
    static func url(for fileName: String) -> URL? {
        let url = directory.appendingPathComponent(fileName)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    static func delete(_ fileName: String) {
        try? FileManager.default.removeItem(at: directory.appendingPathComponent(fileName))
    }

    static func discard(take url: URL?) {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static func deleteAll() {
        try? FileManager.default.removeItem(at: directory)
    }
}
