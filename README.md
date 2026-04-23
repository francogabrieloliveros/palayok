# CMSC 23 - Elbi Food Sharing App

A Flutter-based food sharing application designed to reduce food waste and foster community sharing in Los Baños.

## Architecture (MPS)

We follow the **Model-Provider-Screen (MPS)** architectural pattern:

- **Models** (`lib/models/`): Data structures representing our Firestore documents (e.g., `UserModel`, `ItemModel`).
- **Services** (`lib/services/`): API wrappers handling direct interactions with Firebase (Authentication, Firestore).
- **Providers** (`lib/providers/`): State management layer (using the `provider` package) to handle business logic and trigger UI updates.
- **Screens** (`lib/screens/`): Application UI views constructed using Flutter widgets.

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- A configured Android/iOS emulator or physical device.

### Setup Instructions

1. **Clone the repository and fetch dependencies:**
   ```bash
   flutter pub get
   ```

2. **Firebase Configuration:**
   Ensure `lib/firebase_options.dart` is present in your local codebase. This file contains the API keys needed to connect to the Firebase backend.

3. **Run the Application:**
   ```bash
   flutter run
   ```

## CI/CD Pipeline

This project utilizes **GitHub Actions** for Continuous Integration. On every push or pull request to the `main` branch, the pipeline will:
1. Verify code formatting (`dart format --output=none --set-exit-if-changed .`).
2. Run static code analysis (`flutter analyze`).
3. Execute tests (`flutter test`).
4. Build and upload a debug Android APK artifact.

## Contributing

- Please ensure your local changes pass formatting and testing before creating a Pull Request.
- Follow the MPS architecture for any new features.
- Write tests for substantial logic changes or new widgets.
