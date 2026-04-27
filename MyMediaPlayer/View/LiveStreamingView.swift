//
//  LiveStreamingView.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 24/04/2026.
//

import SwiftUI
import AVKit

struct LiveStreamingView: View {
    @EnvironmentObject private var router: AppRouter
    @StateObject private var vm = PlayerViewModel()
    @StateObject private var network = NetworkMonitor()

    // Defaults (to match your flow)
    private let defaultVideoURL = "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8"
    private let defaultAudioURL = "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3"

    @State private var urlText: String = ""
    @State private var isVideo: Bool = true

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

            VStack(spacing: 14) {
                topBar
                urlEntryBar
                modePicker

                if isVideo {
                    videoCard
                        .padding(.horizontal, 16)
                } else {
                    audioStreamingCard
                        .padding(.horizontal, 16)
                }

                statusArea

                Spacer(minLength: 16)
            }
            .padding(.top, 10)
        }
        .navigationBarHidden(true)
        .onAppear {
            AudioSessionManager.configureForPlayback()
            urlText = defaultVideoURL
            startStream()
        }
        .onChange(of: isVideo) { _, newValue in
            // Switch default URL per mode
            urlText = newValue ? defaultVideoURL : defaultAudioURL
            startStream()
        }
        .onChange(of: network.isConnected) { _, connected in
            vm.handleNetworkChange(isConnected: connected)
            if !connected { PlayerEngine.shared.player.pause() }
        }
    }

    // MARK: - Top Bar (NO external mute button)

    private var topBar: some View {
        HStack {
            Button { router.pop() } label: {
                Image(systemName: "chevron.left")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.blue)
                    .frame(width: 40, height: 40)
                    .background(Color.black.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Spacer()

            Text(isVideo ? "Live Streaming" : "Live Audio Stream")
                .font(.headline.weight(.bold))

            Spacer()

            // ✅ Keep spacing balanced (no mute button here)
            Color.clear.frame(width: 40, height: 40)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - URL Entry

    private var urlEntryBar: some View {
        HStack(spacing: 10) {
            TextField("Enter Stream URL", text: $urlText)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

            Button("Go") { startStream() }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .disabled(!network.isConnected)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Mode Picker

    private var modePicker: some View {
        Picker("", selection: $isVideo) {
            Text("Video").tag(true)
            Text("Audio").tag(false)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
    }

    // MARK: - Video UI

    private var videoCard: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = width * 9 / 16

            ZStack {
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.black.opacity(0.92))

                // Video surface
                InlinePlayerView(player: PlayerEngine.shared.player)
                    .frame(width: width, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .clipped()

                // Buffer overlay
                if vm.isBuffering {
                    VStack(spacing: 10) {
                        ProgressView().tint(.white)
                        Text("Buffering...")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .background(Color.black.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                // Fullscreen button (top-left)
                HStack {
                    ExpandButton {
                        FullscreenPlayerPresenter.present(player: PlayerEngine.shared.player)
                    }
                    .padding(10)

                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(width: width, height: height)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
        }
        .frame(height: UIScreen.main.bounds.width * 9 / 16)
    }

    // MARK: - Audio UI

    private var audioStreamingCard: some View {
        VStack(spacing: 18) {
            // Icon tile
            ZStack {
                RoundedRectangle(cornerRadius: 22)
                    .fill(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.95), Color.purple.opacity(0.70)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 130, height: 130)

                Image(systemName: "music.note")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
            }
            .padding(.top, 6)

            VStack(spacing: 6) {
                Text("Live Audio Stream")
                    .font(.headline.weight(.bold))

                Text(vm.isBuffering ? "Streaming..." : (vm.isPlaying ? "Playing..." : "Paused"))
                    .font(.subheadline)
                    .foregroundStyle(.purple)
            }

            // Decorative waveform (UI only)
            WaveformView()
                .frame(height: 40)
                .padding(.horizontal, 8)

            // Controls row
            HStack(spacing: 22) {
                CircleIconButton(system: "gobackward.10") {
                    vm.seek(to: max(vm.currentTime - 10, 0))
                }

                CircleIconButton(system: vm.isPlaying ? "pause.fill" : "play.fill", filled: true) {
                    vm.playPause()
                }

                CircleIconButton(system: "goforward.10") {
                    vm.seek(to: vm.currentTime + 10)
                }
            }
            .padding(.top, 6)

            // Volume slider (audio only)
            HStack(spacing: 12) {
                Image(systemName: "speaker.fill")
                    .foregroundStyle(.secondary)

                Slider(value: Binding(
                    get: { Double(vm.volume) },
                    set: { vm.volume = Float($0) }
                ), in: 0...1)

                Image(systemName: "speaker.wave.3.fill")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .overlay(
            RoundedRectangle(cornerRadius: 26)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    // MARK: - Status / Errors

    private var statusArea: some View {
        Group {
            if !network.isConnected {
                Text("No Internet Connection")
                    .foregroundStyle(.red)
                    .font(.footnote)
                    .padding(.top, 4)
            } else if let msg = vm.errorMessage {
                Text(msg)
                    .foregroundStyle(.red)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
            } else {
                Color.clear.frame(height: 12)
            }
        }
    }

    // MARK: - Load Stream

    private func startStream() {
        vm.clearError()
        AudioSessionManager.configureForPlayback()

        let trimmed = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), url.scheme != nil else {
            vm.setError("Invalid URL")
            return
        }

        guard network.isConnected else {
            vm.setError("No Internet Connection")
            return
        }

        let item = MediaItem(
            name: isVideo ? "Live Stream" : "Live Audio Stream",
            url: url,
            type: isVideo ? .video : .audio
        )

        vm.load(item: item, playlist: [item])
        PlayerEngine.shared.player.play()
    }
}

// MARK: - Small UI Components (UI only)

private struct CircleIconButton: View {
    let system: String
    var filled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(filled ? .white : .purple)
                .frame(width: filled ? 64 : 46, height: filled ? 64 : 46)
                .background(
                    Group {
                        if filled {
                            Circle().fill(Color.purple)
                        } else {
                            Circle().fill(Color.purple.opacity(0.10))
                        }
                    }
                )
        }
        .buttonStyle(.plain)
    }
}

/// Simple decorative waveform (static UI)
private struct WaveformView: View {
    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            ForEach(0..<18, id: \.self) { i in
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.purple.opacity(0.85))
                    .frame(width: 5, height: barHeight(i))
            }
        }
    }

    private func barHeight(_ i: Int) -> CGFloat {
        let pattern: [CGFloat] = [10, 16, 24, 14, 30, 18, 34, 16, 28, 12, 26, 16, 34, 18, 30, 14, 24, 16]
        return pattern[i % pattern.count]
    }
}
