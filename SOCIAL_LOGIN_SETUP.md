# Social sign-in setup (Google, Facebook, Apple)

The app already contains the full sign-in flow. Each provider still needs its
own console credentials, because those are tied to your Firebase project and
store listings.

Firebase project used by the app: **orange-crush-3c632**

Open **Firebase Console → Authentication → Sign-in method** and enable:
- Google
- Facebook
- Apple

---

## Google

### Android
1. Firebase Console → Project settings → Your apps → Android app
   (`com.example.orange_crush_mobile`).
2. Add your debug **SHA-1** fingerprint. Get it with:
   ```
   cd android
   ./gradlew signingReport
   ```
   Copy the `SHA1` under `Variant: debug`.
3. Download the updated `google-services.json` and replace
   `android/app/google-services.json`.
4. Firebase creates a **Web client** OAuth ID automatically when Google
   sign-in is enabled. `google_sign_in` reads it from `google-services.json`.
   If Google sign-in reports a missing client ID, copy the **Web client ID**
   from Google Cloud Console → APIs & Services → Credentials and re-download
   `google-services.json`.

### iOS
1. In Firebase Console, add the iOS app with bundle ID
   `com.example.orangeCrushMobile`.
2. Download `GoogleService-Info.plist` and add it to
   `ios/Runner/` in Xcode (Runner target, Copy items if needed).
3. Open `GoogleService-Info.plist`, copy `REVERSED_CLIENT_ID`.
4. In `ios/Runner/Info.plist`, replace the placeholder URL scheme
   `com.googleusercontent.apps.000000000000-...` with that value.

---

## Facebook

1. Create an app at <https://developers.facebook.com/apps> and add the
   **Facebook Login** product.
2. Settings → Basic: copy the **App ID** and **Client Token**.
3. Replace the placeholders in `android/app/src/main/res/values/strings.xml`:
   ```xml
   <string name="facebook_app_id">YOUR_APP_ID</string>
   <string name="facebook_client_token">YOUR_CLIENT_TOKEN</string>
   <string name="fb_login_protocol_scheme">fbYOUR_APP_ID</string>
   ```
4. In `ios/Runner/Info.plist`, replace:
   - `FacebookAppID` → your App ID
   - `FacebookClientToken` → your Client Token
   - the `fb000000000000000` URL scheme → `fbYOUR_APP_ID`
5. Facebook Console → Settings → Basic → Android: add the package
   `com.example.orange_crush_mobile` and the same debug/release **SHA-1**.
6. Facebook Console → Settings → Basic → iOS: add bundle ID
   `com.example.orangeCrushMobile`.
7. Firebase Console → Authentication → Facebook: paste the App ID and App
   Secret, then copy the **OAuth redirect URI** back into the Facebook console
   under *Valid OAuth Redirect URIs*.

---

## Apple

### iOS
1. In Apple Developer → Certificates, Identifiers & Profiles → Identifiers,
   enable **Sign in with Apple** for the app identifier.
2. In Xcode, open `ios/Runner.xcworkspace`, select the Runner target →
   Signing & Capabilities → add **Sign in with Apple**. (The entitlements file
   `ios/Runner/Runner.entitlements` is already wired into the project.)
3. Firebase Console → Authentication → Apple:
   - Service ID: your app's Service ID
   - Team ID, Key ID and the `.p8` private key from Apple Developer.
4. Add `https://orange-crush-3c632.firebaseapp.com/__/auth/handler` as a
   Return URL for the Apple Service ID.

### Android
Apple sign-in on Android requires a **Services ID** and a web redirect flow.
The app shows a friendly message instead of failing. If you need Apple
sign-in on Android, follow the `sign_in_with_apple` Android setup guide and
enable Apple in Firebase Authentication.

---

## Behaviour when a provider is not configured

The app never crashes. It shows a message such as:

> Google sign-in is not enabled in Firebase yet. Enable it in Firebase
> Console → Authentication → Sign-in method.

Cancelling the provider sheet simply closes it without an error.

## Bug-report tip

If sign-in opens the provider sheet but Firebase rejects the token, verify
that the package name / bundle ID / SHA-1 in the provider console exactly
matches the app you are running. A mismatch produces
`account-exists-with-different-credential` or `invalid-credential`.
