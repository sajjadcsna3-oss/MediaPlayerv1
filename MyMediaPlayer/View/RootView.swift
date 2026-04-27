//
//  RootView.swift
//  MediaPlayerApp
//
//  Created by Mac Mini on 21/04/2026.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject private var router: AppRouter
    @State private var showSplash = true

    var body: some View {
        NavigationStack(path: $router.path) {
            ZStack {
                if showSplash {
                    SplashView()
                } else {
                    HomeView()
                }
            }
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .home:
                    HomeView()
                case let .audioPlayer(item, playlist):
                    AudioPlayerView(item: item, playlist: playlist)
                case let .videoPlayer(item, playlist):
                    VideoPlayerView(item: item, playlist: playlist)
                case .liveStreaming:
                    LiveStreamingView()
                case .recordedList:
                    RecordedMediaListView()
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                withAnimation(.easeInOut) { showSplash = false }
            }
        }
    }
}
