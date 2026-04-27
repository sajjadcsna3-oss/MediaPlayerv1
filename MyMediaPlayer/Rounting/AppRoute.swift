//
//  AppRoute.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 22/04/2026.
//

import SwiftUI
import Combine
enum AppRoute: Hashable {
    case home
    case audioPlayer(MediaItem, playlist: [MediaItem])
    case videoPlayer(MediaItem, playlist: [MediaItem])
    case liveStreaming
    case recordedList
}
final class AppRouter: ObservableObject {
    @Published var path: [AppRoute] = []

    func push(_ route: AppRoute) { path.append(route) }
    func pop() { _ = path.popLast() }
    func popToRoot() { path.removeAll()
    }
}
