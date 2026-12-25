#if DEBUG
import WebKit

/// Runs only in the GitHub check, on a simulator: opens the game, starts an online match, then plays a hole.
@MainActor
enum SelfTest {
    static func run(_ web: WKWebView) {
        guard ProcessInfo.processInfo.arguments.contains("-selftest") else { return }
        let look = "[location.href,golf.s.mode,document.querySelector('#gl').width+'x'+document.querySelector('#gl').height,"
            + "!!window.webkit.messageHandlers.golf,document.querySelector('#ui').innerText.replace(/\\s+/g,' ').slice(0,220)].join(' | ')"
        let steps: [(Double, String, String)] = [
            (8, "home", look),
            (9, "tap", "document.querySelector('[data-a=multi]').click();document.querySelector('[data-a=online]').click();document.querySelector('[data-a=host]').click();1"),
            (24, "online", look),
            (25, "tap", "document.querySelector('[data-a=home]').click();golf.hole(0,0);1"),
            (36, "hole", look),
        ]
        for (at, name, js) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + at) {
                web.evaluateJavaScript(js) { value, error in
                    print("SELFTEST \(name): \(value ?? "nil") \(error.map { "ERROR \($0)" } ?? "")")
                    fflush(stdout)
                }
            }
        }
    }
}
#endif
