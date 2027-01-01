# Vibe Coded Golf

A 3D golf game for phones. One HTML file, WebGL2, no build step. 36 holes on six courses, 12 challenge holes, solo, pass-and-play, or live with friends.

## Put it online

1. Create a **public** GitHub repo and upload everything in this folder.
2. Repo **Settings > Pages > Deploy from a branch**, pick `main` and `/ (root)`, save.
3. After a minute the game is at `https://USERNAME.github.io/REPO/`.

On iPhone: open it in Safari, tap Share, then **Add to Home Screen**.

## Turn on live multiplayer (free)

1. [Firebase console](https://console.firebase.google.com): create a project. Analytics isn't needed.
2. **Realtime Database > Create database**, start in locked mode.
3. In its **Rules** tab, replace everything with `database.rules.json` and publish.
4. **Authentication > Sign-in method**: turn on **Anonymous**.
5. **Project settings > Your apps > Web**: register an app, then copy the values into `config.js`. Check that `databaseURL` is there.

These values are meant to be public. The rules only let a player change their own line in a room.

## Files

| File | What it is |
|---|---|
| `index.html` | The whole game |
| `config.js` | Firebase settings |
| `database.rules.json` | Database rules to paste into Firebase |
| `manifest.webmanifest`, `sw.js`, `icons/` | Home Screen app, offline play |
| `menu.mp3`, `end.mp3`, `crowd.mp3` | Music and crowd |

Run it locally with `python3 -m http.server`, then open http://localhost:8000.

## Credits

Crowd sounds from [Freesound](https://freesound.org), all Creative Commons 0 (public domain, commercial use allowed): semccab 154399, kirbydx 175409, qubodup 182572, noah0189 264499, deleted_user_2104797 324895 and 324897, SoundsExciting 365132, Breviceps 462362.
