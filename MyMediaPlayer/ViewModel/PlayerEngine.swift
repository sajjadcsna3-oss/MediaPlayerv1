import Foundation
import AVFoundation
import Combine

final class PlayerEngine {
    static let shared = PlayerEngine()
    let player = AVPlayer()
    private init() {}
}

@MainActor
final class PlayerViewModel: ObservableObject {

    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var isBuffering: Bool = false
    @Published private(set) var duration: Double = 0
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var errorMessage: String?

    @Published private(set) var isMuted: Bool = false

    @Published var volume: Float = 0.8 {
        didSet {
            engine.player.volume = volume
            if volume > 0 { setMuted(false) }
        }
    }

    private let engine: PlayerEngine
    private var bag = Set<AnyCancellable>()
    private var timeObserver: Any?

    private var itemStatusCancellable: AnyCancellable?
    private var itemErrorCancellable: AnyCancellable?

    private(set) var playlist: [MediaItem] = []
    private(set) var currentIndex: Int = 0

    init(engine: PlayerEngine = .shared) {
        self.engine = engine
        bindPlayer()
    }

    deinit {
        if let obs = timeObserver { engine.player.removeTimeObserver(obs) }
        itemStatusCancellable?.cancel()
        itemErrorCancellable?.cancel()
    }


    func setError(_ message: String?) { errorMessage = message }
    func clearError() { errorMessage = nil }

    func handleNetworkChange(isConnected: Bool) {
        if isConnected {
            if errorMessage == "No Internet Connection" { clearError() }
        } else {
            setError("No Internet Connection")
        }
    }

    // MARK: - Mute (COMMON LOGIC)

    func toggleMute() {
        setMuted(!isMuted)
    }

    func setMuted(_ muted: Bool) {
        // ✅ single source of truth: AVPlayer
        engine.player.isMuted = muted
        isMuted = muted

        // keep volume non-zero so unmute comes back with sound
        if !muted, engine.player.volume == 0 {
            engine.player.volume = max(volume, 0.6)
        }
    }

    // MARK: - Load

    func load(item: MediaItem, playlist: [MediaItem]) {
        self.playlist = playlist
        self.currentIndex = max(0, playlist.firstIndex(of: item) ?? 0)

        clearError()
        isBuffering = true
        duration = 0
        currentTime = 0

        AudioSessionManager.configureForPlayback()

        let asset = AVURLAsset(url: item.url)
        let playerItem = AVPlayerItem(asset: asset)
        engine.player.replaceCurrentItem(with: playerItem)

        // apply audio state
        engine.player.volume = volume
        engine.player.isMuted = isMuted

        itemStatusCancellable?.cancel()
        itemErrorCancellable?.cancel()

        itemStatusCancellable = playerItem.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self else { return }
                switch status {
                case .readyToPlay:
                    self.isBuffering = false
                case .failed:
                    self.isBuffering = false
                    self.setError(playerItem.error?.localizedDescription ?? "Failed to load media.")
                case .unknown:
                    break
                @unknown default:
                    break
                }
            }

        itemErrorCancellable = playerItem.publisher(for: \.error)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] err in
                guard let self else { return }
                if let err {
                    self.isBuffering = false
                    self.setError(err.localizedDescription)
                }
            }

        Task.detached { [weak self] in
            do {
                let d = try await asset.load(.duration)
                let seconds = CMTimeGetSeconds(d)
                await MainActor.run {
                    self?.duration = seconds.isFinite ? seconds : 0
                }
            } catch {
                await MainActor.run { self?.duration = 0 }
            }
        }
    }

    // MARK: - Controls

    func playPause() {
        if isPlaying { engine.player.pause() }
        else { engine.player.play() }
    }

    func seek(to seconds: Double) {
        let cm = CMTime(seconds: max(0, seconds), preferredTimescale: 600)
        engine.player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    func next() {
        guard !playlist.isEmpty else { return }
        currentIndex = min(currentIndex + 1, playlist.count - 1)
        load(item: playlist[currentIndex], playlist: playlist)
        engine.player.play()
    }

    func prev() {
        guard !playlist.isEmpty else { return }
        currentIndex = max(currentIndex - 1, 0)
        load(item: playlist[currentIndex], playlist: playlist)
        engine.player.play()
    }

    // MARK: - Bind AVPlayer

    private func bindPlayer() {
        timeObserver = engine.player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.3, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            self?.currentTime = CMTimeGetSeconds(time)
        }

        engine.player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.isPlaying = (status == .playing)
                self?.isBuffering = (status == .waitingToPlayAtSpecifiedRate)
            }
            .store(in: &bag)

        // ✅ NEW: keep ViewModel mute state synced with AVPlayer
        engine.player.publisher(for: \.isMuted)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] muted in
                self?.isMuted = muted
            }
            .store(in: &bag)

        // ✅ Optional (recommended): keep volume property synced if user changes elsewhere
        engine.player.publisher(for: \.volume)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] vol in
                // avoid feedback loops
                if self?.volume != vol { self?.volume = vol }
            }
            .store(in: &bag)
    }
}
