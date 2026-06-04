<div align="center">

<!-- Replace with your actual logo -->
<img src="assets/app-icon.png" alt="App Logo" width="150" height="150" />

# PALAYOK

### _Elbi's Community Food Sharing App_

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Firestore%20%7C%20Auth%20%7C%20Storage-FFCA28?logo=firebase)](https://firebase.google.com)

A community-driven mobile application that connects UP Los Baños residents to share surplus food and ingredients — reducing waste, one pantry at a time.

---

## Try It Out

> **Download the latest APK and install it on your Android device.**

<!-- Replace the # with your actual release link -->

[![Download APK](https://img.shields.io/badge/Download-APK-brightgreen?style=for-the-badge&logo=android)](https://drive.google.com/file/d/1vRMZ6n-WfOYVfO38s8PwoGG8_dqV3tdp/view?usp=sharing)

> **Installation:** Enable _Install from Unknown Sources_ in your device settings, then open the downloaded `.apk` file.

</div>

---

## Screenshots

<table>
  <tr>
    <td align="center"><strong>Login / Auth</strong></td>
    <td align="center"><strong>Profile Setup</strong></td>
    <td align="center"><strong>Home Feed</strong></td>
  </tr>
  <tr>
    <td><img src="https://github.com/user-attachments/assets/3c245c61-995e-4704-81b3-d7140a20dc15" width="200"/></td>
    <td><img src="https://github.com/user-attachments/assets/9efb17c4-6512-41ae-a143-10bd3ba0c172" width="200"/></td>
    <td><img src="https://github.com/user-attachments/assets/268ed7bc-dcc6-4add-9e0c-6ebd2d63cfb7" width="200"/></td>
  </tr>
  <tr>
    <td align="center"><strong>Post an Item</strong></td>
    <td align="center"><strong>QR Handshake</strong></td>
    <td align="center"><strong>Notifications</strong></td>
  </tr>
  <tr>
    <td><img src="https://github.com/user-attachments/assets/ae594b20-a793-4f91-9bb9-db67be69fce4" width="200"/></td>
    <td><img src="https://github.com/user-attachments/assets/5902b332-fe7c-44af-8a5b-76fd6e27f3f4" width="200"/></td>
    <td><img src="https://github.com/user-attachments/assets/8c4dc186-d40e-4ceb-90dd-4687bc487f77" width="200"/></td>
  </tr>
  <tr>
    <td align="center"><strong>Leaderboard</strong></td>
    <td align="center"><strong>Messaging</strong></td>
    <td align="center"><strong>Dark Mode</strong></td>
  </tr>
  <tr>
    <td><img src="https://github.com/user-attachments/assets/f1533b38-d16a-4a15-aa4f-3cd4d817bc0d" width="200"/></td>
    <td><img src="https://github.com/user-attachments/assets/72074193-5e77-4697-a613-1978e9f86709" width="200"/></td>
    <td><img src="https://github.com/user-attachments/assets/a2a1ab3e-26d1-400f-918d-b5484a3f3ee0" width="200"/></td>
  </tr>
</table>

---

## Features

### User Roles & Verification

- **Community Member** role — post surplus food or request items from others
- **Verification Selfie** — users take a selfie directly through the app's camera to earn "Verified" status and prevent fake accounts
- **Interests & Dietary Tags** — filter your feed by preferences like Vegan, Halal, Home-Cooked, Raw Ingredients, and more

### The Pantry (CRUD)

- **Post a Surplus Item** — list items you have extra of, complete with a camera photo and an expiration timestamp
- **Claiming System** — request an available item; once the owner accepts, it's marked as "Reserved"
- **Edit & Delete** — owners can update or remove their own postings at any time

### The QR Handshake

A secure exchange confirmation flow to prevent ghosting:

1. The **Giver** generates a unique QR code inside the app
2. The **Receiver** scans it at the moment of exchange using their phone's camera
3. The posting status automatically updates to **"Completed"**

### Proximity & Smart Alerts

- **Push Notifications** for new items matching a user's dietary tags within their discovery radius
- **Pick-up Reminders** sent 1 hour before the agreed meeting time
- **Discovery Radius Setting** — users control how far away they want to see items
- **Notification Preferences** — toggle each notification type on or off

### Bonus Features

| Feature                | Description                                                     |
| ---------------------- | --------------------------------------------------------------- |
| Top Givers Leaderboard | Community badges for the most active food sharers               |
| In-App Messaging       | Chat with other users to coordinate meetups                     |
| Dark Mode              | Full support for system-wide light/dark themes                  |
| Recipe Suggestions     | Get recipe ideas based on items currently available in the feed |

---

## Tech Stack

| Layer         | Technology                                                                                                                                     |
| ------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Framework     | [Flutter](https://flutter.dev)                                                                                                                 |
| Database      | [Firebase Cloud Firestore](https://firebase.google.com/docs/firestore)                                                                         |
| Auth          | [Firebase Authentication](https://firebase.google.com/docs/auth)                                                                               |
| Storage       | [Firebase Storage](https://firebase.google.com/docs/storage)                                                                                   |
| QR Generation | [qr_flutter](https://pub.dev/packages/qr_flutter)                                                                                              |
| QR Scanning   | [mobile_scanner](https://pub.dev/packages/mobile_scanner)                                                                                      |
| Location      | [flutter_map](https://pub.dev/packages/flutter_map) / [google_maps_flutter](https://pub.dev/packages/google_maps_flutter) _(update as needed)_ |
| Notifications | Firebase Cloud Messaging (FCM)                                                                                                                 |

---

## Getting Started (Development)

### Prerequisites

- Flutter SDK `>=3.0.0`
- Dart SDK `>=3.0.0`
- A Firebase project with Firestore, Auth, and Storage enabled
- Android Studio or VS Code with the Flutter plugin

### Setup

```bash
# 1. Clone the repository
git clone https://github.com/francogabrieloliveros/palayok.git
cd palayok

# 2. Install dependencies
flutter pub get

# 3. Setup you Firebase files

# 4. Add a .env referencing the .env.example

# 5. Generate a private key from Project Settings > Service Accounts in Firebase and place it to assets/ as "service_account.json"

# 6. Run the app
flutter run
```

> Make sure you have a `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) from your Firebase Console placed in the correct directories. These are excluded from version control for security.

---

## Project Structure (MPS)

```
lib/
├── main.dart
├── models/          # Data structures representing our Firestore documents (e.g., UserModel, ItemModel).
├── screens/         # Application UI views constructed using Flutter widgets.
├── services/        # API wrappers handling direct interactions with Firebase (Authentication, Firestore).
└── providers/       # State management layer (using the provider package) to handle business logic and trigger UI updates.
```
