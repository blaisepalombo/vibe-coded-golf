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
            // Pictures for the App Store page.
            (37, "SHOT-1-tee", "golf.setup(0,0);document.querySelector('#msg').textContent='';1"),
            (45, "tap", "golf.hole(4,1);1"), (52, "SHOT-2-lava", "1"),
            (60, "tap", "golf.hole(2,3);1"), (67, "SHOT-3-sea", "document.querySelector('#cm').click();1"),
            (75, "tap", "document.querySelector('[data-bag=x]').click();document.querySelector('#mb').click();document.querySelector('[data-a=home]').click();document.querySelector('[data-a=yinz]').click();for(let i=0;i<5;i++){document.querySelector('[data-a=ynew]').click();document.querySelector('[data-yp=fit]').click();document.querySelector('[data-a=rnd]').click();document.querySelector('[data-a=ysave]').click()}1"),
            (79, "SHOT-4-yinz", "1"),
            (87, "tap", "document.querySelector('[data-a=yface]').click();document.querySelector('[data-tb=\"5\"]').click();1"),
            (91, "SHOT-5-creator", "1"),
            (99, "tap", "document.querySelector('[data-a=ysave]').click();document.querySelector('[data-a=home]').click();1"),
            (103, "SHOT-6-home", "1"),
            (112, "end", "1"),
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
