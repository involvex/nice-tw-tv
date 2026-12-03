import AVFoundation
import AVKit
import Flutter
import UIKit
import WebKit

/// iOS Picture-in-Picture for the Twitch embed WKWebView.
///
/// Twitch puts the `<video>` inside a cross-origin iframe, so PiP is triggered
/// by injecting an all-frames user script that listens for a `postMessage`, then
/// posting that message from the main frame (parents may postMessage to children).
final class PipChannel: NSObject {
  static let channelName = "tv.nice.nice_tv/pip"
  private static var pipHookAssocKey: UInt8 = 0

  private var autoPipEnabled = false
  private var inPipMode = false
  private var channel: FlutterMethodChannel?

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call: call, result: result)
    }
    observePipNotifications()
    configureAudioSession()
  }

  private func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isPipSupported":
      result(isPipSupported())
    case "enterPip":
      result(enterPip())
    case "setAutoEnter":
      let args = call.arguments as? [String: Any]
      autoPipEnabled = args?["enabled"] as? Bool ?? false
      if autoPipEnabled {
        configureAudioSession()
      }
      result(nil)
    case "isInPipMode":
      result(inPipMode)
    case "prepareEmbedPlayer":
      result(prepareEmbedPlayer())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func isPipSupported() -> Bool {
    if #available(iOS 14.0, *) {
      return AVPictureInPictureController.isPictureInPictureSupported()
    }
    return false
  }

  @discardableResult
  private func prepareEmbedPlayer() -> Bool {
    guard let webView = findWebView() else { return false }
    installPipHook(on: webView)
    configureAudioSession()
    return true
  }

  @discardableResult
  private func enterPip() -> Bool {
    guard isPipSupported() else { return false }
    guard let webView = findWebView() else { return false }
    installPipHook(on: webView)
    configureAudioSession()
    triggerPip(in: webView)
    return true
  }

  private func installPipHook(on webView: WKWebView) {
    if objc_getAssociatedObject(webView, &Self.pipHookAssocKey) as? Bool == true {
      return
    }
    let source = """
    (function() {
      if (window.__niceTvPipInstalled) return;
      window.__niceTvPipInstalled = true;
      function requestPip() {
        try {
          var v = document.querySelector('video');
          if (!v || !document.pictureInPictureEnabled) return;
          if (document.pictureInPictureElement) return;
          v.requestPictureInPicture().catch(function() {});
        } catch (e) {}
      }
      window.addEventListener('message', function(e) {
        try {
          if (e.data && e.data.__niceTvPip) requestPip();
        } catch (err) {}
      });
    })();
    """
    let script = WKUserScript(
      source: source,
      injectionTime: .atDocumentStart,
      forMainFrameOnly: false
    )
    webView.configuration.userContentController.addUserScript(script)
    objc_setAssociatedObject(
      webView,
      &Self.pipHookAssocKey,
      true,
      .OBJC_ASSOCIATION_RETAIN_NONATOMIC
    )
    // Ensure already-loaded frames also get the listener.
    webView.evaluateJavaScript(source, completionHandler: nil)
  }

  private func triggerPip(in webView: WKWebView) {
    let js = """
    (function() {
      var msg = {__niceTvPip: true};
      try { window.postMessage(msg, '*'); } catch (e) {}
      var iframes = document.querySelectorAll('iframe');
      for (var i = 0; i < iframes.length; i++) {
        try { iframes[i].contentWindow.postMessage(msg, '*'); } catch (e) {}
      }
    })();
    """
    webView.evaluateJavaScript(js, completionHandler: nil)
  }

  private func findWebView() -> WKWebView? {
    for window in allWindows() {
      if let webView = findWebView(in: window) {
        return webView
      }
    }
    return nil
  }

  private func findWebView(in view: UIView) -> WKWebView? {
    if let webView = view as? WKWebView {
      return webView
    }
    for subview in view.subviews {
      if let webView = findWebView(in: subview) {
        return webView
      }
    }
    return nil
  }

  private func allWindows() -> [UIWindow] {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
  }

  private func configureAudioSession() {
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .moviePlayback, options: [])
      try session.setActive(true, options: [])
    } catch {
      // PiP may still work if the session was configured elsewhere.
    }
  }

  private func observePipNotifications() {
    let center = NotificationCenter.default
    center.addObserver(
      self,
      selector: #selector(pipDidStart),
      name: NSNotification.Name.AVPictureInPictureControllerDidStartPictureInPicture,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(pipDidStop),
      name: NSNotification.Name.AVPictureInPictureControllerDidStopPictureInPicture,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(appWillResignActive),
      name: UIApplication.willResignActiveNotification,
      object: nil
    )
  }

  @objc private func pipDidStart() {
    inPipMode = true
  }

  @objc private func pipDidStop() {
    inPipMode = false
  }

  @objc private func appWillResignActive() {
    guard autoPipEnabled else { return }
    guard let webView = findWebView() else { return }
    installPipHook(on: webView)
    configureAudioSession()
    triggerPip(in: webView)
  }
}

private extension NSNotification.Name {
  static let AVPictureInPictureControllerDidStartPictureInPicture =
    NSNotification.Name("AVPictureInPictureControllerDidStartPictureInPictureNotification")
  static let AVPictureInPictureControllerDidStopPictureInPicture =
    NSNotification.Name("AVPictureInPictureControllerDidStopPictureInPictureNotification")
}
