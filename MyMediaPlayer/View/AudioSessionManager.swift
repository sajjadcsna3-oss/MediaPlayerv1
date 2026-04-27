//
//  AudioSessionManager.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 23/04/2026.
//
import Foundation
import AVFoundation

enum AudioSessionManager {
    static func configureForPlayback() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .moviePlayback, options: [])
            try session.setActive(true)
        } catch {
            // keep silent (simple)
        }
    }
}
