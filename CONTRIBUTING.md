# Contributing to LiftUp

Thank you for contributing! External developers can clone, develop, run debug builds, and submit Pull Requests without needing access to official release signing keys or production Firebase credentials.

## Local Setup

1. **Clone and install dependencies:**
   ```bash
   git clone https://github.com/theAbinash/GYM.git
   cd GYM
   flutter pub get
   ```

2. **Configure a local Firebase project (for Auth & Firestore features):**
   - Create a free Firebase project in the [Firebase Console](https://console.firebase.google.com/) and register an Android app with package name `com.lftup`.
   - Either run `flutterfire configure` **or** copy the provided templates and fill in your own Firebase dev project values:
     - `android/app/google-services.json.example` -> `android/app/google-services.json`
     - `lib/firebase_options.dart.example` -> `lib/firebase_options.dart`
   - Enable **Email/Password**, **Google Sign-In**, and **Phone** in your dev Firebase project if testing authentication flows.

3. **Run or build in debug mode:**
   ```bash
   flutter run
   # or build a debug APK:
   flutter build apk --debug
   ```
   *(Debug builds use Android's default debug keystore automatically—you do **not** need `android/key.properties` or a release `.jks` keystore.)*

4. **Submit a Pull Request:**
   - Create a feature/fix branch from `main`.
   - Run `flutter analyze` and `flutter test` before opening your PR.
   - Never commit `google-services.json`, `firebase_options.dart`, `key.properties`, `.jks`/`.keystore` files, or `.env` files.
