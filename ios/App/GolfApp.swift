import AudioToolbox
import AVFoundation
import StoreKit
import SwiftUI
import UIKit
import WebKit

@main
struct GolfApp: App {
    init() {
        // Play sound even when the phone is on silent, like other games with their own sound switch.
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
    }

    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea(.all)
                .background(Color("Sky").ignoresSafeArea())
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
        }
    }
}

struct GameView: UIViewRepresentable {
    func makeCoordinator() -> Bridge { Bridge() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(GameFiles(), forURLScheme: GameFiles.scheme)
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "golf")
        // The game stays quiet until checkMusic() has looked for somebody's own music.
        config.userContentController.addUserScript(
            WKUserScript(source: "window.otherOn=true;window.holdFirst=true", injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = UIColor(named: "Sky")
        web.scrollView.backgroundColor = UIColor(named: "Sky")
        web.scrollView.isScrollEnabled = false
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        context.coordinator.web = web
        web.load(URLRequest(url: GameFiles.home))
        #if DEBUG
        SelfTest.run(web)
        #endif
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}
}

/// Serves the game from inside the app, so it opens with no signal.
final class GameFiles: NSObject, WKURLSchemeHandler {
    static let scheme = "golf"
    static let home = URL(string: "golf://app/index.html")!

    private static let types = [
        "html": "text/html", "js": "text/javascript", "mp3": "audio/mpeg",
        "png": "image/png", "webmanifest": "application/manifest+json", "json": "application/json",
    ]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, let root = Bundle.main.resourceURL?.appendingPathComponent("Web").standardizedFileURL
        else { return task.didFailWithError(URLError(.badURL)) }
        let name = url.path.isEmpty || url.path == "/" ? "index.html" : String(url.path.dropFirst())
        let file = root.appendingPathComponent(name).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file) else {
            task.didReceive(HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: nil)!)
            return task.didFinish()
        }
        let type = Self.types[file.pathExtension.lowercased()] ?? "application/octet-stream"
        let headers = ["Content-Type": type, "Content-Length": String(data.count), "Cache-Control": "no-cache"]
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}

/// What the game asks the phone to do: tap, open the share sheet, and ask for a rating.
@MainActor
final class Bridge: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    weak var web: WKWebView?
    private var light = UIImpactFeedbackGenerator(style: .light)
    private var medium = UIImpactFeedbackGenerator(style: .medium)
    private var heavy = UIImpactFeedbackGenerator(style: .heavy)
    private var notice = UINotificationFeedbackGenerator()

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(cameBack), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(leaving), name: UIApplication.willResignActiveNotification, object: nil)
    }

    private var check = 0

    /// Is another app playing? The game's own sound would count, so it stops for a moment first.
    /// It only takes the sound for itself after a clear no. Otherwise it plays along with the music.
    private func checkMusic() {
        check += 1
        let mine = check
        web?.evaluateJavaScript("window.audioHold&&audioHold()", completionHandler: nil)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(0.4))
            let session = AVAudioSession.sharedInstance()
            var clear = 0
            for _ in 0..<6 where clear < 2 {
                try? await Task.sleep(for: .seconds(0.25))
                clear = session.isOtherAudioPlaying || session.secondaryAudioShouldBeSilencedHint ? 0 : clear + 1
            }
            let other = clear < 2
            guard let self, mine == self.check, UIApplication.shared.applicationState == .active else { return }
            _ = try? await self.web?.evaluateJavaScript("window.otherAudio&&otherAudio(\(other));0")
        }
    }

    /// Control Center or another app is coming up, and music may be about to start there. Let go of the sound first.
    @objc private func leaving() {
        check += 1
        web?.evaluateJavaScript("window.audioHold&&audioHold()", completionHandler: nil)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { checkMusic() }

    /// Sound and vibration both go dead while the app is away, so both start over when it returns.
    @objc private func cameBack() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.mixWithOthers])
        try? session.setActive(true)
        checkMusic()
        light = UIImpactFeedbackGenerator(style: .light)
        medium = UIImpactFeedbackGenerator(style: .medium)
        heavy = UIImpactFeedbackGenerator(style: .heavy)
        notice = UINotificationFeedbackGenerator()
        medium.prepare()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        if let kind = body["buzz"] as? String { buzz(kind) }
        if body["music"] != nil { checkMusic() }
        if let text = body["share"] as? String { share(text) }
        if body["rate"] != nil, let scene = web?.window?.windowScene { AppStore.requestReview(in: scene) }
    }

    private func buzz(_ kind: String) {
        switch kind {
        case "perfect": heavy.impactOccurred()
        case "over", "wet": notice.notificationOccurred(.warning)
        case "birdie", "par": notice.notificationOccurred(.success)
        case "ace":
            for i in 0..<5 {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.09) { self.heavy.impactOccurred() }
            }
        case "turn":
            // Somebody may have put the phone down, so this is the full vibration and not a light tap.
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { AudioServicesPlaySystemSound(kSystemSoundID_Vibrate) }
        case "sand": light.impactOccurred()
        default: medium.impactOccurred(intensity: 0.7)
        }
    }

    private func share(_ text: String) {
        guard let web, var top = web.window?.rootViewController else { return }
        while let next = top.presentedViewController { top = next }
        let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = web
        sheet.popoverPresentationController?.sourceRect = CGRect(x: web.bounds.midX, y: web.bounds.midY, width: 1, height: 1)
        top.present(sheet, animated: true)
    }

    // The game stays in the app; any outside link opens in Safari.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        guard action.targetFrame?.isMainFrame ?? true, let url = action.request.url, url.scheme != GameFiles.scheme
        else { return decisionHandler(.allow) }
        if url.scheme == "https" { UIApplication.shared.open(url) }
        decisionHandler(.cancel)
    }

    // iOS can shut the page down while the app is in the background.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.load(URLRequest(url: GameFiles.home))
    }
}
