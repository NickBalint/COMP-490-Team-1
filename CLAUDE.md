# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

iFitness is a cross-platform Flutter fitness companion app with Firebase backend. It features email/password authentication, Firestore-based user profiles, a static workout library, and a placeholder AI chat assistant.

**Dart SDK**: ^3.10.1 | **Firebase Project ID**: ifitnes

## Build & Development Commands

```bash
flutter pub get              # Install dependencies
flutter run                  # Run in debug mode
flutter build apk            # Build Android APK
flutter analyze              # Run linter (flutter_lints)
flutter test                 # Run widget tests (test/ directory)
flutter clean                # Clean build artifacts
flutterfire configure        # Regenerate Firebase platform configs
```

## Architecture

### State Management
Provider + ChangeNotifier pattern. Services are registered as providers in `main.dart` and accessed via `context.read<T>()` (one-time) or `context.watch<T>()` (reactive rebuilds).

### Layer Structure
- **`lib/services/`** — Business logic as ChangeNotifier services:
  - `auth_service.dart` — Firebase Auth sign-up/login/logout + Firestore user profile CRUD
  - `chat_service.dart` — Placeholder AI with keyword-matching responses (800ms simulated delay)
  - `workout_service.dart` — Static workout data, filtering by difficulty/equipment
- **`lib/models/`** — Data classes with Firestore serialization (`toMap()`/`fromMap()`):
  - `user.dart` — uid, email, fitnessLevel, equipment, stats, hasCompletedSetup
  - `workout.dart` — Workout and Exercise models
  - `chat_message.dart` — Chat message with isUser flag
- **`lib/screens/`** — UI screens (login, signup, setup, home, AI assistant, profile, workout plan, main navigation)
- **`lib/theme/app_theme.dart`** — Material 3 theme with color palette (Primary: #6C63FF, Secondary: #3DD598, Accent: #FF6B6B)

### Barrel Exports
Each layer has an export file: `services/services.dart`, `models/models.dart`, `screens/screens.dart`.

### Firebase/Firestore Schema
```
users/{uid} → uid, email, fitnessLevel?, equipment[]?, hasCompletedSetup, workoutsCompleted, streakDays, caloriesBurned
```

### Auth Flow
Sign-up → creates Firebase Auth account + Firestore user doc → setup screen (fitness level, equipment) → home. Login → fetches user profile from Firestore → home or setup if incomplete.

## Code Conventions

- Files: `snake_case.dart` | Classes: `PascalCase` | Variables/methods: `camelCase`
- One class per file, services extend `ChangeNotifier` and call `notifyListeners()`
- Firebase exceptions are caught and mapped to user-friendly error strings
- `TextEditingController` and `ScrollController` are disposed in `dispose()`
- Android minSdk: 23

When I report a bug, don't start by trying to fix it. Instead, start by writing a test that reproduces the bug. Then, have subagents try to fix the bug and prove it with a passing test.
