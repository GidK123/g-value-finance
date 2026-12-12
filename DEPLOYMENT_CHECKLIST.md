# Deployment Checklist

## Firebase setup

1. Select the production Firebase project and sign in with the Firebase CLI.
2. Enable Authentication, Firestore, Cloud Functions, and Messaging.
   - In Firebase Authentication, enable the Phone sign-in provider for SMS resets.
   - Configure Android SHA fingerprints and iOS app settings for phone verification.
3. Register the Android app with package ID `com.gvalue.sitifinance` and the existing web app.
4. Run `flutterfire configure --project=<project-id>` and verify `lib/firebase_options.dart`
   contains real app IDs for each supported platform. Firebase client configuration values
   are public identifiers, not server secrets.
5. Configure Firebase App Check if you want App Check enabled:
   - Android: Play Integrity for release builds; register debug tokens only for local debug.
   - Web: provide a reCAPTCHA v3 site key with
     `--dart-define=FIREBASE_APP_CHECK_WEB_SITE_KEY=<site-key>`. Without a site key,
     Firebase initializes and the app loads without web App Check.
   - The Vercel authentication endpoints still verify App Check tokens. Login,
     registration, and access requests require App Check to be configured unless the
     backend verification policy is changed separately.
   - Test App Check before enforcing it in the Firebase console.
6. Set server secrets with Firebase Secret Manager:
   - `firebase functions:secrets:set RESEND_API_KEY`
   Never place secret values in Flutter or source control.
7. Deploy rules and functions only after staging validation:
   - `firebase deploy --only firestore:rules`
   - `cd functions && npm install && npm run build`
   - `firebase deploy --only functions`
   Cloud Functions remain in use for non-payment services such as member
   authentication. Paystack payments are handled separately by the Vercel project.

## Android

1. Create a Google Play Developer account and enable Play App Signing.
2. The Android application ID is `com.gvalue.sitifinance`; do not change it after release.
3. Keep `android/upload-keystore.jks` and `android/key.properties` in a secure backup.
   Both are git-ignored; never commit them or share their passwords.
4. If creating a replacement upload key, create `android/key.properties` with
   `storePassword`, `keyPassword`, `keyAlias`, and `storeFile` entries.
5. Set `android:usesCleartextTraffic="false"` and review manifest permissions.
6. Generate valid Firebase Android options for the final application ID.
7. Run:
   - `flutter pub get`
   - `flutter analyze`
   - `flutter test`
   - `flutter build appbundle --release`

## Play Store

1. Upload an AAB to Internal Testing.
2. Use Closed Testing after internal verification.
3. Complete store listing:
   - Name: G-Value Siti Finance
   - Short description: 80 characters maximum
   - Full description
   - 512 x 512 icon
   - 1024 x 500 feature graphic
   - 1080 x 1920 screenshots
   - Privacy Policy URL
   - Content rating
4. Complete Data Safety: financial data, phone number, identity documents, transaction data.
5. Keep the target SDK aligned with the current Flutter SDK and minimum SDK at 21 or higher.
6. Complete production rollout after testing.

## Paystack

1. Start with test keys.
2. Deploy `G:\g-value-backend` with `vercel --prod`.
3. Add `PAYSTACK_SECRET_KEY` in the Vercel project under Settings > Environment Variables.
   Add `PAYSTACK_PUBLIC_KEY` to the frontend Vercel project for
   `--dart-define=PAYSTACK_PUBLIC_KEY=<public-key>`. The app will show
   `Paystack key missing` if this public key is not configured.
4. The Flutter app uses Vercel's hosted-checkout initialization and verification endpoints.
   The current API verifies Paystack status but does not credit Firestore account balances.
5. Switch to live secret keys only after the live account is approved. Store the secret
   only in Vercel's environment settings, never in the Flutter app or source control.
6. Direct withdrawals remain disabled until a server-verified balance, transaction PIN,
   approval, and idempotent transfer workflow is implemented.
