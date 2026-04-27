//
//  MuteButton.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 23/04/2026.
//
import SwiftUI

struct MuteButton: View {
    let isMuted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(Color.black.opacity(0.35))
                .clipShape(Circle())
        }
        .accessibilityLabel(isMuted ? "Unmute" : "Mute")
    }
}
