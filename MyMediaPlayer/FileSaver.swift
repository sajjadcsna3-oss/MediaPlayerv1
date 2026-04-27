//
//  FileSaver.swift
//  MediaPlayerApp
//
//  Created by Mac Mini on 21/04/2026.
//

import Foundation

enum FileSaver {

    static func documentsDirectory() throws -> URL {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw NSError(domain: "docs", code: 1)
        }
        return docs
    }

    static func saveToDocuments(data: Data, suggestedName: String, ext: String) throws -> URL {
        let docs = try documentsDirectory()
        let fileURL = docs.appendingPathComponent("\(suggestedName)_\(UUID().uuidString).\(ext)")
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    /// Copies file into Documents and returns the new URL.
    static func copyToDocuments(from sourceURL: URL, suggestedName: String? = nil) throws -> URL {
        let fm = FileManager.default
        let docs = try documentsDirectory()

        let ext = sourceURL.pathExtension.isEmpty ? "dat" : sourceURL.pathExtension
        let base = (suggestedName?.isEmpty == false) ? suggestedName! : sourceURL.deletingPathExtension().lastPathComponent
        let destURL = docs.appendingPathComponent("\(base)_\(UUID().uuidString).\(ext)")

        if fm.fileExists(atPath: destURL.path) {
            try fm.removeItem(at: destURL)
        }

        try fm.copyItem(at: sourceURL, to: destURL)
        return destURL
    }
}
