//
//  MyMediaPlayerApp.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 22/04/2026.
//
import SwiftUI

@main
struct MyMediaPlayerApp: App {
    @StateObject private var router = AppRouter()
    @StateObject private var store = MediaStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(router)
                .environmentObject(store)
        }
    }
}
