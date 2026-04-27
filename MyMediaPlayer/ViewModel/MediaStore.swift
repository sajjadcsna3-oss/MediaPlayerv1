//
//
// MediaStore.swift
// MediaPlayerApp
//
import Foundation
import AVFoundation
import SwiftUI
import Combine
@MainActor
final class MediaStore: ObservableObject {

    @Published private(set) var audios: [MediaItem] = []
    @Published private(set) var videos: [MediaItem] = []
    @Published private(set) var recorded: [MediaItem] = []

    private let fileName = "media_store.json"

    // Thumbnail cache (in-memory)
    private var thumbCache: [UUID: Image] = [:]

    // Prevent duplicate heavy work
    private var thumbInFlight = Set<UUID>()
    private var durationInFlight = Set<UUID>()

    // Background queue for heavy work
    private let workQueue = DispatchQueue(label: "MediaStore.WorkQueue", qos: .userInitiated)

    // Sample URLs
    let sampleVideoURL = URL(string: "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4")
    let sampleAudioURL = URL(string: "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3")

    init() {
        Task { await load() }
        seedBundleSamples()
    }

    private func seedBundleSamples() {
        if let audioURL = Bundle.main.url(forResource: "sample", withExtension: "mp3") {
            audios.append(MediaItem(name: "Dreams", url: audioURL, type: .audio))
        }
        if let videoURL = Bundle.main.url(forResource: "sample", withExtension: "mp4") {
            videos.append(MediaItem(name: "Nature", url: videoURL, type: .video))
        }
        if let aURL = sampleAudioURL {
            audios.append(MediaItem(name: "SoundHelix Song-1 (Remote)", url: aURL, type: .audio))
        }
        if let vURL = sampleVideoURL {
            videos.append(MediaItem(name: "Big Buck Bunny (Remote)", url: vURL, type: .video))
        }

        // Optional: prefetch metadata lightly
        Task { await prefetchVisibleMetadata() }
    }

    // MARK: - Public

    func add(_ item: MediaItem) {
        switch item.type {
        case .audio: audios.insert(item, at: 0)
        case .video: videos.insert(item, at: 0)
        }
        recorded.insert(item, at: 0)

        Task {
            await save()
            // fetch duration/thumb in background later
            requestDuration(for: item)
            requestThumbnail(for: item)
        }
    }

    // Rename / Delete / Share
    func rename(item: MediaItem, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        updateItem(id: item.id) { $0.name = trimmed }
        Task { await save() }
    }

    func delete(item: MediaItem) {
        audios.removeAll { $0.id == item.id }
        videos.removeAll { $0.id == item.id }
        recorded.removeAll { $0.id == item.id }

        thumbCache[item.id] = nil
        thumbInFlight.remove(item.id)
        durationInFlight.remove(item.id)

        if item.url.isFileURL {
            try? FileManager.default.removeItem(at: item.url)
        }
        Task { await save() }
    }

    func shareURL(for item: MediaItem) -> URL { item.url }

    // MARK: - UI helpers

    func durationText(for item: MediaItem) -> String {
        guard let d = item.duration, d.isFinite, d > 0 else { return "--:--" }
        let s = Int(d)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    func thumbnail(for item: MediaItem) -> Image? {
        thumbCache[item.id]
    }

    /// Call from row onAppear (lightweight request)
    func requestThumbnail(for item: MediaItem) {
        guard item.type == .video else { return }
        if thumbCache[item.id] != nil { return }
        if thumbInFlight.contains(item.id) { return }

        thumbInFlight.insert(item.id)

        workQueue.async { [weak self] in
            guard let self else { return }
            let img = self.generateThumbnailSync(url: item.url)

            Task { @MainActor in
                if let img { self.thumbCache[item.id] = img }
                self.thumbInFlight.remove(item.id)
            }
        }
    }

    /// Call from row onAppear (lightweight request)
    func requestDuration(for item: MediaItem) {
        if item.duration != nil { return }
        if durationInFlight.contains(item.id) { return }

        durationInFlight.insert(item.id)

        workQueue.async { [weak self] in
            guard let self else { return }
            let dur = self.loadDurationSync(url: item.url)

            Task { @MainActor in
                self.updateItem(id: item.id) { $0.duration = dur }
                self.durationInFlight.remove(item.id)
            }
        }
    }

    /// Optional: Prefetch first few items only (avoid heavy all at once)
    func prefetchVisibleMetadata(limit: Int = 6) async {
        let list = Array((videos + audios).prefix(limit))
        for item in list {
            requestDuration(for: item)
            requestThumbnail(for: item)
        }
    }

    // MARK: - Heavy work (SYNC, background only)

    private func loadDurationSync(url: URL) -> Double? {
        let asset = AVURLAsset(url: url)
        let d = asset.duration
        let seconds = CMTimeGetSeconds(d)
        if seconds.isFinite, seconds > 0 { return seconds }
        return nil
    }

    private func generateThumbnailSync(url: URL) -> Image? {
        let asset = AVURLAsset(url: url)
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = CGSize(width: 240, height: 240)

        do {
            let cg = try gen.copyCGImage(at: CMTime(seconds: 0.3, preferredTimescale: 600), actualTime: nil)
            let ui = UIImage(cgImage: cg)
            return Image(uiImage: ui)
        } catch {
            return nil
        }
    }

    // MARK: - Find / Update

    private func updateItem(id: UUID, mutate: (inout MediaItem) -> Void) {
        func update(_ arr: inout [MediaItem]) {
            if let idx = arr.firstIndex(where: { $0.id == id }) {
                mutate(&arr[idx])
            }
        }
        update(&audios)
        update(&videos)
        update(&recorded)
    }

    // MARK: - Persistence

    private func storeURL() -> URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent(fileName)
    }

    private func save() async {
        guard let url = storeURL() else { return }
        let payload = Persisted(audios: audios, videos: videos, recorded: recorded)
        do {
            let data = try JSONEncoder().encode(payload)
            try data.write(to: url, options: .atomic)
        } catch { }
    }

    private func load() async {
        guard let url = storeURL(),
              FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            let data = try Data(contentsOf: url)
            let payload = try JSONDecoder().decode(Persisted.self, from: data)
            self.audios = payload.audios
            self.videos = payload.videos
            self.recorded = payload.recorded
        } catch { }
    }

    private struct Persisted: Codable {
        var audios: [MediaItem]
        var videos: [MediaItem]
        var recorded: [MediaItem]
    }
}
