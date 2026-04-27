//
//  AudioPlayerView.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 22/04/2026.
//
import SwiftUI
import AVKit

struct AudioPlayerView: View {
    @EnvironmentObject private var router: AppRouter
    @StateObject private var vm = PlayerViewModel()

    let item: MediaItem
    let playlist: [MediaItem]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.black, Color.purple.opacity(0.45)],
                           startPoint: .top,
                           endPoint: .bottom)
            .ignoresSafeArea()

            SystemPlayerView(player: PlayerEngine.shared.player, showsPlaybackControls: true)
                .ignoresSafeArea()

            Button { router.pop() } label: {
                Image(systemName: "chevron.left")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(Color.black.opacity(0.35))
                    .clipShape(Circle())
            }
            .padding(.leading, 12)
            .padding(.top, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            MuteButton(isMuted: vm.isMuted) { vm.toggleMute() }
                .padding(.trailing, 12)
                .padding(.top, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .navigationBarHidden(true)
        .onAppear {
            vm.load(item: item, playlist: playlist)
            PlayerEngine.shared.player.play()
        }
    }
}
