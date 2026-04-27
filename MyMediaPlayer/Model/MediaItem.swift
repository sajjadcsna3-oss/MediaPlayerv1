//
//  MediaItem.swift
//  MediaPlayerApp
//
//  Created by Mac Mini on 21/04/2026.
//
import Foundation

enum MediaType: String, Codable {
    case audio
    case video
}

struct MediaItem: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var url: URL
    var type: MediaType
    var duration: Double? // seconds (optional)
    var createdAt: Date

    init(id: UUID = UUID(),
         name: String,
         url: URL,
         type: MediaType,
         duration: Double? = nil,
         createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.url = url
        self.type = type
        self.duration = duration
        self.createdAt = createdAt
    }
}
