import AppKit
@preconcurrency import AVFoundation
import Foundation
import Observation
import QuartzCore
import SwiftUI

public enum CameraMirrorStatus: Equatable, Sendable {
    case idle
    case requestingPermission
    case running
    case denied
    case unavailable
    case error(String)
}

/// Abstract capture session interface for deterministic unit testing of strict camera teardown.
public protocol CameraSessionControlling: AnyObject, Sendable {
    var isRunning: Bool { get }
    func start()
    func stop()
}

private final class RealAVCaptureSessionController: CameraSessionControlling, @unchecked Sendable {
    let session: AVCaptureSession
    private let queue = DispatchQueue(label: "com.notchflow.camera.session", qos: .userInteractive)

    init(session: AVCaptureSession) {
        self.session = session
    }

    var isRunning: Bool {
        session.isRunning
    }

    func start() {
        let s = session
        queue.async {
            if !s.isRunning {
                s.startRunning()
            }
        }
    }

    func stop() {
        let s = session
        queue.async {
            if s.isRunning {
                s.stopRunning()
            }
            s.beginConfiguration()
            for input in s.inputs {
                s.removeInput(input)
            }
            s.commitConfiguration()
        }
    }
}

/// Quick front-camera mirror with strict privacy & zero-battery-waste guarantees:
/// The capture session ONLY starts when the user explicitly selects the Mirror tab while expanded,
/// and stops/tears down immediately when closing the notch or switching tabs.
@MainActor
@Observable
public final class CameraMirrorController {
    public private(set) var status: CameraMirrorStatus = .idle
    public private(set) var activeCaptureSession: AVCaptureSession?
    public private(set) var startCallCount: Int = 0
    public private(set) var stopCallCount: Int = 0

    private var controller: (any CameraSessionControlling)?
    private let customSessionFactory: (() -> (any CameraSessionControlling)?)?

    public init(customSessionFactory: (() -> (any CameraSessionControlling)?)? = nil) {
        self.customSessionFactory = customSessionFactory
    }

    public var isSessionActive: Bool {
        status == .running && controller != nil
    }

    public func activate() {
        guard status != .running && status != .requestingPermission else { return }

        if let factory = customSessionFactory {
            if let mock = factory() {
                controller = mock
                mock.start()
                startCallCount += 1
                status = .running
            } else {
                status = .unavailable
            }
            return
        }

        let auth = AVCaptureDevice.authorizationStatus(for: .video)
        switch auth {
        case .authorized:
            startBuiltInCameraSession()
        case .notDetermined:
            status = .requestingPermission
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    guard self.status == .requestingPermission else { return }
                    if granted {
                        self.startBuiltInCameraSession()
                    } else {
                        self.status = .denied
                    }
                }
            }
        case .denied, .restricted:
            status = .denied
        @unknown default:
            status = .unavailable
        }
    }

    public func deactivate() {
        if let ctrl = controller {
            ctrl.stop()
            stopCallCount += 1
            controller = nil
        }
        activeCaptureSession = nil
        if status == .running || status == .requestingPermission {
            status = .idle
        }
    }

    private func startBuiltInCameraSession() {
        guard let device = selectBuiltInFrontCamera() else {
            status = .unavailable
            return
        }

        do {
            let session = AVCaptureSession()
            session.beginConfiguration()
            session.sessionPreset = .medium // Balanced sharpness & ultra-low thermal footprint
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) {
                session.addInput(input)
            }
            session.commitConfiguration()

            let realController = RealAVCaptureSessionController(session: session)
            self.controller = realController
            self.activeCaptureSession = session
            realController.start()
            self.startCallCount += 1
            self.status = .running
        } catch {
            self.status = .error(error.localizedDescription)
        }
    }

    /// Strictly prefers the built-in MacBook FaceTime camera so Continuity Camera on iPhone is never woken accidentally.
    private func selectBuiltInFrontCamera() -> AVCaptureDevice? {
        let builtInDiscovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera],
            mediaType: .video,
            position: .unspecified
        )
        if let builtIn = builtInDiscovery.devices.first {
            return builtIn
        }
        return AVCaptureDevice.default(for: .video)
    }
}

/// Horizontally mirrored live preview layer backed by Core Animation.
public struct CameraPreviewView: NSViewRepresentable {
    public let session: AVCaptureSession

    public init(session: AVCaptureSession) {
        self.session = session
    }

    public func makeNSView(context: Context) -> CameraPreviewNSView {
        let view = CameraPreviewNSView()
        view.setSession(session)
        return view
    }

    public func updateNSView(_ nsView: CameraPreviewNSView, context: Context) {
        nsView.setSession(session)
    }
}

public final class CameraPreviewNSView: NSView {
    private let previewLayer = AVCaptureVideoPreviewLayer()

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = CALayer()
        layer?.backgroundColor = NSColor.black.cgColor
        previewLayer.videoGravity = .resizeAspectFill
        // Mirror horizontally for natural mirror feel
        previewLayer.transform = CATransform3DMakeScale(-1, 1, 1)
        layer?.addSublayer(previewLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func setSession(_ session: AVCaptureSession) {
        if previewLayer.session !== session {
            previewLayer.session = session
        }
    }

    public override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer.frame = bounds
        CATransaction.commit()
    }
}
