# StudyMind

My study app: a personal AI professor for your own PDFs.

**Web:** https://arafaty-i.github.io/StudyMind/  
**Android:** download the APK from [Releases](https://github.com/ArafatY-I/StudyMind/releases)

## Features

- A library for your PDFs that remembers where you stopped reading
- Questions answered with page references
- Voice conversation in English
- Notes, quizzes and flashcards from the pages you pick
- Study time and quiz scores on the home screen
- Google or email sign-in, with notes and progress synced
- Light and dark themes

## Built with

Flutter, Riverpod, Firebase Authentication, Cloud Firestore and a small Cloudflare
Worker that runs the AI. Everything runs on free plans.

## Good to know

- PDF files stay on your device. To answer you, parts of them (text and page images)
  are sent to an online AI service, so don't use private files.
- Scanned PDFs have no text, so most questions about them won't work.
- The AI has a daily free limit. If it stops answering, try again the next day.
- AI answers can be wrong. Check the page they point to.
- Voice works best in Chrome or Edge on the web.

## Run it yourself

You need Flutter 3.44 or newer.

```bash
flutter create --org app.studymind --platforms=android,web .
flutter pub get
flutter run
```

Without Firebase settings the app starts in demo mode.

### Firebase

1. Create a project on the free Spark plan.
2. Turn on Email/Password and Google under Authentication.
3. Create a Firestore database and publish the rules in `firestore.rules`.
4. Add a web app and an Android app (package `app.studymind.studymind`). For Google
   sign-in on Android, add your signing key's SHA-1 and SHA-256.
5. Copy `firebase.example.json` to `firebase.local.json`, fill it in, and run:

```bash
flutter run --dart-define-from-file=firebase.local.json
```

### GitHub builds

The `CI` workflow tests the app and builds the APK. `Deploy web` publishes the website
to GitHub Pages. They use these repository secrets:

| Secret | Contents |
|---|---|
| `FIREBASE_CONFIG_JSON` | Settings for the Android app |
| `FIREBASE_WEB_CONFIG_JSON` | Settings for the web app |
| `ANDROID_KEYSTORE_BASE64` | Signing key in base64 (alias `androiddebugkey`, password `android`) |

The AI server has its own [setup notes](server/README.md), and the design is described
in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).
