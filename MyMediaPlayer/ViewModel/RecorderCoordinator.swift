//
//  RecorderCoordinator.swift
//  MediaPlayerApp
//
//  Created by Mac Mini on 21/04/2026.
//
import Foundation
import SwiftUI
import AVFoundation
import UIKit

enum RecorderCoordinator {

    // MARK: Audio Recording
    static func presentAudioRecorder(onFinish: @escaping (URL?) -> Void) {
        Task { @MainActor in
            // Microphone permission
            let session = AVAudioSession.sharedInstance()
            switch session.recordPermission {
            case .granted:
                break
            case .denied:
                onFinish(nil)
                return
            case .undetermined:
                let ok = await withCheckedContinuation { cont in
                    session.requestRecordPermission { granted in
                        cont.resume(returning: granted)
                    }
                }
                if !ok { onFinish(nil); return }
            @unknown default:
                onFinish(nil)
                return
            }

            guard let top = topViewController() else { onFinish(nil); return }
            let vc = AudioRecordViewController(onFinish: onFinish)
            top.present(vc, animated: true)
        }
    }

    // MARK: Video Recording (Camera)
    static func presentVideoRecorder(onFinish: @escaping (URL?) -> Void) {
        Task { @MainActor in
            // Camera permission
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            if status == .notDetermined {
                let ok = await withCheckedContinuation { cont in
                    AVCaptureDevice.requestAccess(for: .video) { granted in
                        cont.resume(returning: granted)
                    }
                }
                if !ok { onFinish(nil); return }
            } else if status != .authorized {
                onFinish(nil)
                return
            }

            guard UIImagePickerController.isSourceTypeAvailable(.camera),
                  let top = topViewController() else {
                onFinish(nil)
                return
            }

            let picker = UIImagePickerController()
            picker.sourceType = .camera
            picker.mediaTypes = ["public.movie"]
            picker.videoQuality = .typeHigh

            let delegate = VideoPickerDelegate(onFinish: onFinish)
            objc_setAssociatedObject(picker, "delegate", delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            picker.delegate = delegate

            top.present(picker, animated: true)
        }
    }

    @MainActor private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
        let windowScene = scenes.first { $0 is UIWindowScene } as? UIWindowScene
        let root = windowScene?.keyWindow?.rootViewController
        return root?.topMost()
    }
}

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

// MARK: - Video Delegate
private final class VideoPickerDelegate: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
    let onFinish: (URL?) -> Void
    init(onFinish: @escaping (URL?) -> Void) { self.onFinish = onFinish }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true) { self.onFinish(nil) }
    }

    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        let url = info[.mediaURL] as? URL
        picker.dismiss(animated: true) { self.onFinish(url) }
    }
}

// MARK: - Audio Recorder VC
private final class AudioRecordViewController: UIViewController {
    private let onFinish: (URL?) -> Void
    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private let label = UILabel()
    private let button = UIButton(type: .system)

    init(onFinish: @escaping (URL?) -> Void) {
        self.onFinish = onFinish
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .formSheet
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        label.text = "00:00"
        label.font = .monospacedDigitSystemFont(ofSize: 20, weight: .semibold)
        label.textAlignment = .center

        button.setTitle("Start", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .bold)
        button.addTarget(self, action: #selector(toggleRecord), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [label, button])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.7)
        ])
    }

    @objc private func toggleRecord() {
        if recorder == nil {
            start()
        } else {
            stop()
        }
    }

    private func start() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch {
            onFinish(nil)
            dismiss(animated: true)
            return
        }

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 2,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            onFinish(nil)
            dismiss(animated: true)
            return
        }
        let url = docs.appendingPathComponent("audio_\(UUID().uuidString).m4a")

        do {
            let rec = try AVAudioRecorder(url: url, settings: settings)
            rec.record()
            recorder = rec
            button.setTitle("Stop", for: .normal)
            startTimer()
        } catch {
            onFinish(nil)
            dismiss(animated: true)
        }
    }

    private func stop() {
        recorder?.stop()
        let url = recorder?.url
        recorder = nil
        stopTimer()
        onFinish(url)
        dismiss(animated: true)
    }

    private func startTimer() {
        let start = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            let sec = Int(Date().timeIntervalSince(start))
            self?.label.text = String(format: "%02d:%02d", sec / 60, sec % 60)
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
