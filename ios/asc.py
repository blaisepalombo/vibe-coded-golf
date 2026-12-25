"""Gets App Store Connect ready: registers the app's ID, then checks that the listing exists."""
import json, os, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

BUNDLE, NAME = "com.blaisepalombo.vibecodedgolf", "Vibe Coded Golf"
key = os.environ["APP_STORE_CONNECT_PRIVATE_KEY"].replace("\\n", "\n").strip() + "\n"


def call(method, path, body=None):
    now = int(time.time())
    token = jwt.encode({"iss": os.environ["APP_STORE_CONNECT_ISSUER_ID"].strip(), "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"},
                       key, algorithm="ES256", headers={"kid": os.environ["APP_STORE_CONNECT_KEY_ID"].strip()})
    req = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path, method=method,
                                 data=json.dumps(body).encode() if body else None,
                                 headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        if e.code == 401:
            sys.exit("::error::Apple did not accept the key. Check that all three secrets come from the same key.")
        sys.exit(f"::error::Apple said {e.code}: {e.read().decode()[:600]}")


q = urllib.parse.quote(BUNDLE)
if not any(b["attributes"]["identifier"] == BUNDLE for b in call("GET", f"bundleIds?filter[identifier]={q}")["data"]):
    call("POST", "bundleIds", {"data": {"type": "bundleIds", "attributes": {"identifier": BUNDLE, "name": NAME, "platform": "IOS"}}})
    print("Registered", BUNDLE)
if not call("GET", f"apps?filter[bundleId]={q}")["data"]:
    sys.exit(f"::error::The key works. Now make the listing: App Store Connect > Apps > + > New App, platform iOS, Bundle ID {BUNDLE}, SKU vibecodedgolf. Then run this again.")
print("App Store Connect is ready")
