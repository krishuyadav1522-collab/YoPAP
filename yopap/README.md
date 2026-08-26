# YoPAP — Your Personal AI Photographer

> **Capture memories, not just photos.**

YoPAP is an AI-powered photography assistant that helps you capture better photos by providing real-time guidance, automatic scene detection, and intelligent shot composition — all on your Android device.

---

## Current Phase: Phase 0 — Project Setup

This is the initial scaffold of the YoPAP Flutter application. At this stage:

- ✅ Flutter project created with package identifier `com.yopap.app`
- ✅ Android platform target configured
- ✅ Welcome screen implemented (cinematic dark theme)
- ✅ Project structure ready for Riverpod, Clean Architecture, and MVVM

**Not yet implemented:** camera, AI, MediaPipe, voice guidance, authentication, cloud services, or the YoPAP feature screens.

---

## Project Structure

```
yopap/
├── lib/
│   └── main.dart          # App entry point + Phase 0 welcome screen
├── android/               # Android platform project
├── test/                  # Widget & unit tests
├── pubspec.yaml           # Dependencies
└── README.md              # This file
```

> Future phases will introduce feature-based folders under `lib/features/`, shared infrastructure under `lib/core/`, and Riverpod providers under `lib/providers/`.

---

## How to Run the Application

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) (stable channel)
- Android SDK + an Android emulator or physical device

### Steps

```bash
# 1. Navigate into the project
cd C:\Projects\yopap

# 2. Install dependencies
flutter pub get

# 3. List connected devices / emulators
flutter devices

# 4. Run on a connected Android device or emulator
flutter run
```

To target a specific device:

```bash
flutter run -d <device-id>
```

---

## How to Run flutter analyze

```bash
flutter analyze
```

A clean project should report:

```
No issues found!
```

---

## How to Run Tests

```bash
flutter test
```

---

## Architecture Notes (Future Phases)

| Layer          | Location                    | Technology       |
|----------------|-----------------------------|------------------|
| State / DI     | `lib/providers/`            | Riverpod         |
| Features       | `lib/features/<name>/`      | MVVM             |
| Core / Shared  | `lib/core/`                 | Clean Arch ports |
| Data           | `lib/features/<name>/data/` | Repository pattern |

---

## Flutter Version

Built with **Flutter 3.44.9** (Dart 3.12.2) — stable channel.
