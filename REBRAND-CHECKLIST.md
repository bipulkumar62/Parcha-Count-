# Parcha Count Rebrand Checklist

The in-repo rebrand is complete. This file records what changed and the
external console steps that still need account access.

## What changed in the repository

| Area | Old | New |
|------|-----|-----|
| App display name | EasyCheck Online | Parcha Count |
| Android application ID | `com.easycheck.online.easycheck_online` | `com.parchacount.online` |
| Android namespace / MainActivity | `com.easycheck.online.easycheck_online` | `com.parchacount.online` |
| Dart package (pubspec) | `easycheck_online` | `parcha_count` |
| Android launcher + splash icon | old C mark | new clipboard mark |
| Web / PWA icons + favicon | old C mark | new clipboard mark |
| Play Store icon + feature graphic | EasyCheck Online | Parcha Count |
| In-app logo (`BrandMark`) | `easycheck_logo_mark_square.png` | `parcha_count_logo_mark.png` |
| Privacy Policy / Terms / Delete account | EasyCheck Online | Parcha Count |

New brand images:

- `assets/images/parcha_count_logo_mark.png` - canonical square mark used in the app.
- `store_assets/parcha_count_logo_full.png` - full lock-up with the wordmark, for future store artwork (not bundled in the app).

The master image is `store_assets/brand_source/master_logo_whatsapp.jpeg`.
Regenerate icons with:

```powershell
powershell -ExecutionPolicy Bypass -File tools\generate_brand_assets.ps1
powershell -ExecutionPolicy Bypass -File tools\generate_store_assets.ps1
```

## Intentionally unchanged

- **Firebase project ID:** `easycheck-online`. Renaming a Firebase project is not
  supported and would disconnect the existing database, Auth users and Storage.
- **Firebase Hosting site:** `easycheck-online`. The deployed privacy/terms URLs
  keep working until a new hosting site is created and the Play listing is updated.
- **Release keystore alias/file:** `easycheck` / `easycheck-release.jks` in
  `android/key.properties`. Keep using the same signing key so future releases
  remain upgrade-compatible.
- **Internal Flutter storage keys:** `easycheck_last_role` and
  `easycheck_language_code`. Keeping them preserves existing users' saved role
  and language choice.
- **Stitch prototype folders:** `stitch_easycheck_*`. They are historical design
  references and are excluded from analysis.

## Required external steps

### 1. Register the new Android app in Firebase

The build compiles with the edited `google-services.json`, but Firebase will not
trust the new package until it is registered.

1. Open the Firebase console for project **easycheck-online**.
2. Project settings -> Your apps -> **Add app** -> Android.
3. Package name: `com.parchacount.online`
4. App nickname: `Parcha Count`.
5. Add the debug and release **SHA-1** and **SHA-256** fingerprints.
6. Download the new config and replace
   `android/app/google-services.json`.
7. Rebuild the app.

Without this step, Google Sign-In fails on Android (often `ApiException: 10`),
and App Check / Firebase requests can be rejected.

While in the console, also update user-facing external names:

- Firebase project display name (Project settings) to `Parcha Count`.
- Google Cloud OAuth consent screen app name to `Parcha Count`.

The Firebase **project ID** must remain `easycheck-online`.

### 2. Google Sign-In OAuth client

Adding the Firebase Android app and SHA fingerprints creates the Android OAuth
client automatically. Confirm the Google provider is enabled under
**Authentication -> Sign-in method**, then rebuild and test sign-in on a device.

### 3. App Check (if enabled)

Register `com.parchacount.online` for Play Integrity and add a new debug token
for local development under **App Check**.

### 4. Google Play Console

An Android application ID cannot be changed on an existing Play listing. This
package is a **new app**:

- Create a new Play Console app for `com.parchacount.online`.
- Upload the new AAB (the existing signing key can be reused).
- Copy the listing copy from the old app and use the refreshed real-app
  screenshots in `store_assets/screenshots/` (captured after the rebrand).
- Update the privacy policy, terms and account-deletion URLs if hosting moves.

### 5. Hosting / public URLs (optional)

To replace `easycheck-online.web.app` with a Parcha Count domain:

1. Create a new Firebase Hosting site (the name must be available).
2. Update `firebase.json` -> `hosting.site`.
3. Deploy and update every store-listing/legal URL.
4. Keep the Firebase project ID as `easycheck-online`.

## Verification already run

- `flutter pub get` - passed.
- `flutter analyze` - no issues.
- `flutter test` - 74 tests passed.
- `flutter build apk --debug` - built successfully.
- `flutter build web --release` - built successfully.
- Store screenshots captured from the Flutter Web build at 1080 × 1920
  (`store_assets/screenshots/`).
- `aapt dump badging` confirms:
  - package `com.parchacount.online`
  - application label `Parcha Count`
  - launchable activity `com.parchacount.online.MainActivity`
