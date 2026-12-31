# StudyMind

Your personal AI professor: a PDF library, questions answered with page references,
voice conversation, notes, quizzes, flashcards and a study dashboard.

PDF files and study data stay on the device; passages of the PDF are sent to the AI.
The app points at a shared AI server by default; see [server/README.md](server/README.md)
to run your own. Voice uses the browser's or phone's speech engine (on the web, use
Chrome or Edge).

## Run it

Needs Flutter 3.44 or newer.

```bash
flutter create --org app.studymind --platforms=android,web .
flutter pub get
flutter run                  # demo mode, no cloud account
```

## Web version

`flutter run -d chrome` runs it locally. To publish it on GitHub Pages: in the repository,
open **Settings → Pages** and set **Source** to **GitHub Actions**, then open
**Actions → Deploy web → Run workflow**. The address is
`https://<user>.github.io/<repository>/`.

In the browser, PDFs are stored in that browser only. Clearing site data removes them.

## Without installing Flutter

Push this folder to a GitHub repository. The `CI` workflow analyzes, tests and builds
an APK; download it from the run's **Artifacts** section and install it on your phone.
(The hidden `.github` folder must be included.)

## Connect Firebase (free Spark plan)

1. Reuse an existing Firebase project if you have a suitable one. Otherwise create one.
2. Do **not** upgrade to Blaze or link billing.
3. Authentication → Sign-in method → enable **Email/Password**.
4. Firestore Database → create it, then paste `firestore.rules` into the Rules tab and publish.
   If the project already holds another app's data, merge the rules instead of replacing them.
5. Project settings → add an **Android app** with package name `app.studymind.studymind`.
   For Google sign-in on Android, enable **Google** under Sign-in method and add the SHA-1
   and SHA-256 fingerprints of your signing key to that app.
6. Copy `firebase.example.json` to `firebase.local.json` and fill it in:

| Key | Where to find it (Project settings) |
|---|---|
| FIREBASE_API_KEY | Web API key, or `current_key` in google-services.json |
| FIREBASE_APP_ID | The Android app's "App ID" |
| FIREBASE_MESSAGING_SENDER_ID | Cloud Messaging sender ID / project number |
| FIREBASE_PROJECT_ID | Project ID |
| FIREBASE_AUTH_DOMAIN | Leave empty for Android |

7. `flutter run --dart-define-from-file=firebase.local.json`

For CI builds, save the file's contents as a repository secret named `FIREBASE_CONFIG_JSON`.
To sign every APK with the same key, save the keystore as base64 in a secret named
`ANDROID_KEYSTORE_BASE64` (alias `androiddebugkey`, passwords `android`). Never commit it.

Feedback sent from the Profile page appears in Firestore under `feedback`.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the design and costs.
