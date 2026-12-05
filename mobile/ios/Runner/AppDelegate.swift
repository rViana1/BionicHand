import Flutter
import AVFoundation
import Vision
import CoreImage

final class HandCamera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
  private let session = AVCaptureSession()
  private let queue = DispatchQueue(label: "bionic.camera")
  private let context = CIContext()
  private var frame: [String: Any] = [:]
  private let lock = NSLock()
  private var lastTime: CFTimeInterval = 0
  private var channel: FlutterMethodChannel!
  func install(_ messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "bionic/hand_camera", binaryMessenger: messenger)
    channel.setMethodCallHandler { [self] call, result in
      if call.method == "frame" {
        lock.lock(); let copy = frame; lock.unlock(); result(copy); return
      }
      if call.method == "stop" {
        queue.async { self.session.stopRunning(); self.lock.lock(); self.frame = [:]; self.lock.unlock() }
        result(nil); return
      }
      if call.method == "cameras" {
        result(AVCaptureDevice.devices(for: .video).map { ["id": $0.uniqueID, "name": $0.localizedName] }); return
      }
      guard call.method == "start" else { result(FlutterMethodNotImplemented); return }
      let id = (call.arguments as? [String: Any])?["id"] as? String
      AVCaptureDevice.requestAccess(for: .video) { granted in
        guard granted else { DispatchQueue.main.async { result(FlutterError(code: "permission", message: "Permita o acesso à câmara nas Definições.", details: nil)) }; return }
        self.queue.async {
          do {
            self.session.stopRunning()
            self.session.beginConfiguration()
            self.session.sessionPreset = .vga640x480
            self.session.inputs.forEach { self.session.removeInput($0) }
            self.session.outputs.forEach { self.session.removeOutput($0) }
            guard let device = AVCaptureDevice.devices(for: .video).first(where: { id == nil || $0.uniqueID == id }) else {
              self.session.commitConfiguration()
              throw NSError(domain: "camera", code: 1, userInfo: [NSLocalizedDescriptionKey: "Nenhuma câmara encontrada."])
            }
            let input = try AVCaptureDeviceInput(device: device)
            guard self.session.canAddInput(input) else { self.session.commitConfiguration(); throw NSError(domain: "camera", code: 2) }
            self.session.addInput(input)
            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: self.queue)
            guard self.session.canAddOutput(output) else { self.session.commitConfiguration(); throw NSError(domain: "camera", code: 3) }
            self.session.addOutput(output)
            #if os(iOS)
            if let connection = output.connection(with: .video), connection.isVideoOrientationSupported { connection.videoOrientation = .portrait }
            #endif
            self.session.commitConfiguration()
            self.session.startRunning()
            DispatchQueue.main.async { result(nil) }
          } catch { DispatchQueue.main.async { result(FlutterError(code: "camera", message: error.localizedDescription, details: nil)) } }
        }
      }
    }
  }
  func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
    let now = CACurrentMediaTime()
    guard now - lastTime >= 0.1, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
    lastTime = now
    let image = CIImage(cvPixelBuffer: buffer)
    let request = VNDetectHumanHandPoseRequest()
    request.maximumHandCount = 1
    var points = [[Double]]()
    var failure: String?
    do {
      try VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up).perform([request])
      if let hand = request.results?.first {
        let joints: [VNHumanHandPoseObservation.JointName] = [.wrist, .thumbCMC, .thumbMP, .thumbIP, .thumbTip, .indexMCP, .indexPIP, .indexDIP, .indexTip, .middleMCP, .middlePIP, .middleDIP, .middleTip, .ringMCP, .ringPIP, .ringDIP, .ringTip, .littleMCP, .littlePIP, .littleDIP, .littleTip]
        let recognized = try hand.recognizedPoints(.all)
        for joint in joints {
          guard let p = recognized[joint], p.confidence >= 0.3 else { points = []; break }
          // Pixel coordinates preserve aspect ratio for joint angles.
          points.append([Double(p.x) * image.extent.width, Double(1 - p.y) * image.extent.height])
        }
      }
    } catch { failure = error.localizedDescription }
    let jpeg = context.jpegRepresentation(of: image, colorSpace: CGColorSpaceCreateDeviceRGB(), options: [:])
    var next: [String: Any] = ["points": points, "timestamp": now]
    if let jpeg = jpeg { next["jpeg"] = FlutterStandardTypedData(bytes: jpeg) }
    if let failure = failure { next["error"] = failure }
    lock.lock(); frame = next; lock.unlock()
  }
}
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let handCamera = HandCamera()
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "HandCamera") {
      handCamera.install(registrar.messenger())
    }
  }
}
