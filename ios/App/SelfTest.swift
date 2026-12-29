#if DEBUG
import WebKit

/// Runs only in the GitHub check, on a simulator. One launch sets up one scene, then freezes it for a picture.
@MainActor
enum SelfTest {
    private static let look = "golf.gset({hat:1,hatc:3,shirt:3,hs:2,hc:4,beard:2,gl:3,mt:2});"
    private static let skip = "for(let i=0;i<420;i++)golf.tick(1/60);"
    private static let tap = "const T=q=>document.querySelector(q).click();"
    private static let scenes: [String: String] = [
        "online": tap + "T('[data-a=multi]');T('[data-a=online]');T('[data-a=host]');1",
        "1-tee": look + "golf.hole(0,0);" + skip + "1",
        "2-lava": "golf.gset({hat:11,shirt:9,hs:3,hc:2,beard:4,mt:2});golf.hole(4,1);" + skip + "1",
        "3-putt": look + "golf.hole(5,2);" + skip + "golf.setup(golf.s.W.pin.x+2,golf.s.W.pin.d-6);for(let i=0;i<120;i++)golf.tick(1/60);1",
        "4-clubs": tap + look + "golf.hole(3,1);" + skip + "T('#cm');1",
        "5-yinz": tap + "T('[data-a=yinz]');for(const n of ['Yinzer','Birdie','Big Rick','Nana','Ace','Bogey']){T('[data-a=ynew]');T('[data-yp=fit]');T('[data-a=rnd]');document.querySelector('#gname').value=n;T('[data-a=ysave]')}1",
        "6-creator": tap + look + "T('[data-a=yinz]');T('[data-a=yface]');T('[data-tb=\"5\"]');1",
        "7-home": look + "1",
        "8-challenge": look + "golf.chal(10);for(let i=0;i<200;i++)golf.tick(1/60);1",
    ]

    static func run(_ web: WKWebView) {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-scene"), i + 1 < args.count, let js = scenes[args[i + 1]] else { return }
        waitThen(web, js: js, tries: 0)
    }

    private static func waitThen(_ web: WKWebView, js: String, tries: Int) {
        after(1) {
            web.evaluateJavaScript("(()=>{const s=document.querySelector('[data-a=tskip]');if(s)s.click();return typeof golf==='object'&&!!document.querySelector('.hm')})()") { ready, _ in
                guard ready as? Bool == true else {
                    if tries < 90 { waitThen(web, js: js, tries: tries + 1) } else { say("ERROR the game never opened") }
                    return
                }
                web.evaluateJavaScript(js) { _, error in
                    if let error { say("ERROR \(error)") }
                    after(16) {
                        web.evaluateJavaScript("golf.stop=true;[location.href,isSecureContext,navigator.audioSession&&navigator.audioSession.type,golf.ac()&&golf.ac().state,golf.s.mode,golf.thumbs(),document.querySelector('#ui').innerText.replace(/\\s+/g,' ').slice(0,200)].join(' | ')") { value, error in
                            if let error { say("ERROR \(error)") }
                            say("READY \(value ?? "")")
                        }
                    }
                }
            }
        }
    }

    private static func after(_ seconds: Double, _ body: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { body() }
    }

    private static func say(_ text: String) {
        print("SELFTEST", text)
        fflush(stdout)
    }
}
#endif
