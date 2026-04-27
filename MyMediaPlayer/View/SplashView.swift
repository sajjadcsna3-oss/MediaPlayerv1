//
//  SplashView.swift
//  MediaPlayerApp
//
//  Created by Mac Mini on 21/04/2026.
//
import SwiftUI

struct SplashView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.purple.opacity(0.95), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                ZStack {
                    RoundedRectangle(cornerRadius: 30)
                        .fill(Color.white.opacity(0.12))
                        .frame(width: 140, height: 140)

                    Image(systemName: "play.fill")
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 8) {
                    Text("Media Player")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)

                    Text("Play Everything")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }

                ProgressView()
                    .tint(.white)
                    .padding(.top, 10)
            }
        }
    }
}
