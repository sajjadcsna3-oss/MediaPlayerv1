//
//  ExpandButton.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 23/04/2026.
//
import SwiftUI

struct ExpandButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(Color.black.opacity(0.35))
                .clipShape(Circle())
        }
        .accessibilityLabel("Full Screen")
    }
}
