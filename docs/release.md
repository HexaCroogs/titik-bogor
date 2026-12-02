# Building the release app

A release build is the app people install. It talks to the live server, so it has its own
settings file, and it refuses to start when those settings are wrong.

## One-time setup

1. The signing key and `mobile/android/key.properties` are set up as in step 50. The key lives outside the repository
   (`C:\Dev\keys`). Keep a copy somewhere else too: a lost key means no more updates under the same app.
2. Make the release settings file. It is not committed, because it holds the map provider's key:
   ```powershell
   cd C:\Dev\titik-bogor\mobile
   Copy-Item env\prod.example.json env\prod.json
   ```
   Open `env\prod.json` and fill in `API_BASE_URL` (the live server, with `https://` and ending in `/api/v1`),
   the tile provider's address with its key, its credit, and `CONTACT_EMAIL`.

## Build

```powershell
cd C:\Dev\titik-bogor\mobile
flutter build apk --release --dart-define-from-file=env/prod.json
```
The file is `build\app\outputs\flutter-apk\app-release.apk`. For Google Play, build the bundle instead:
```powershell
flutter build appbundle --release --dart-define-from-file=env/prod.json
```

## Install on a phone

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb install -r build\app\outputs\flutter-apk\app-release.apk
```
If Android says the signature does not match, an older debug build is installed: uninstall it first with
`& $adb uninstall com.titikbogor.titik_bogor`.

## The safety check

When a release build starts, `ReleaseCheck` (`lib/core/config/release_check.dart`) looks at the settings. If the API
address is not `https://`, the map still uses OpenStreetMap's public server, the tile provider has no credit, or
`CONTACT_EMAIL` is empty, the app shows a list of what to fix instead of starting. Debug builds (`flutter run`) are never
checked.

## Google Play

- Privacy policy link: `https://YOUR-DOMAIN/privacy`.
- Let Google manage the app signing key (Play App Signing); the key from step 50 becomes the upload key.
- The app has the server's address built in. Before a public release, move the server to a domain of your own
  (see `docs/deployment.md`, "Change the domain") and build with the new address.
