//
//  FullscreenPlayerPresenter.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 23/04/2026.
//
//
//  FullscreenPlayerPresenter.swift
//  MyMediaPlayer
//
//  Created by Mac Mini on 23/04/2026.
//

import UIKit
import AVKit
import Combine

enum FullscreenPlayerPresenter {

    @MainActor
    static func present(player: AVPlayer) {
        guard let top = topViewController() else { return }

        let vc = MuteablePlayerViewController()
        vc.player = player
        vc.showsPlaybackControls = true
        vc.modalPresentationStyle = .fullScreen

        top.present(vc, animated: true) {
            player.play()
        }
    }

    @MainActor
    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
        let windowScene = scenes.first { $0 is UIWindowScene } as? UIWindowScene
        let root = windowScene?.keyWindow?.rootViewController
        return root?.topMost()
    }
}

// MARK: - Custom AVPlayerViewController with Top-Right Mute Toggle Overlay

private final class MuteablePlayerViewController: AVPlayerViewController {

    private let muteButton = UIButton(type: .system)
    private var bag = Set<AnyCancellable>()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupMuteButton()
        bindMuteState()
    }

    private func setupMuteButton() {
        muteButton.translatesAutoresizingMaskIntoConstraints = false
        muteButton.tintColor = .white
        muteButton.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        muteButton.layer.cornerRadius = 21
        muteButton.clipsToBounds = true

        // tappable
        muteButton.addTarget(self, action: #selector(toggleMute), for: .touchUpInside)

        view.addSubview(muteButton)

        // ✅ Top-right position (like your screenshot)
        NSLayoutConstraint.activate([
            muteButton.widthAnchor.constraint(equalToConstant: 42),
            muteButton.heightAnchor.constraint(equalToConstant: 42),
            muteButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            muteButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12)
        ])

        updateMuteIcon(isMuted: player?.isMuted ?? false)
    }

    private func bindMuteState() {
        // Keep icon synced if muted elsewhere
        player?.publisher(for: \.isMuted)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] muted in
                self?.updateMuteIcon(isMuted: muted)
            }
            .store(in: &bag)
    }

    @objc private func toggleMute() {
        guard let player else { return }
        player.isMuted.toggle()
        updateMuteIcon(isMuted: player.isMuted)
    }

    private func updateMuteIcon(isMuted: Bool) {
        let name = isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill"
        let img = UIImage(systemName: name)
        muteButton.setImage(img, for: .normal)
        muteButton.accessibilityLabel = isMuted ? "Unmute" : "Mute"
    }
}

// MARK: - Helpers

private extension UIWindowScene {
    var keyWindow: UIWindow? { windows.first { $0.isKeyWindow } }
}

private extension UIViewController {
    func topMost() -> UIViewController {
        if let presented = presentedViewController { return presented.topMost() }
        if let nav = self as? UINavigationController { return nav.visibleViewController?.topMost() ?? nav }
        if let tab = self as? UITabBarController { return tab.selectedViewController?.topMost() ?? tab }
        return self
    }
}
