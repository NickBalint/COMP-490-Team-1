<p align="center">
  <img src="Glossy purple _iF_ app icon.png" alt="iFitness Logo" width="120" height="120" style="border-radius: 20px;" />
</p>

<h1 align="center">iFitness</h1>

<p align="center">
  <strong>AI-Powered Fitness Companion</strong><br/>
  A cross-platform Flutter app that generates personalized workout plans, tracks your progress, and adapts to your goals through an intelligent AI assistant.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.10+-0175C2?logo=dart" alt="Dart" />
  <img src="https://img.shields.io/badge/Firebase-Backend-FFCA28?logo=firebase" alt="Firebase" />
  <img src="https://img.shields.io/badge/OpenAI-GPT--4o--mini-412991?logo=openai" alt="OpenAI" />
</p>

---

## Features

### AI Workout Plan Generation
- Generates personalized weekly workout plans using OpenAI GPT-4o-mini
- Tailored to your fitness level (Beginner, Intermediate, Advanced) and available equipment
- Assigns workouts to specific days with balanced muscle group distribution
- Regenerate your plan anytime from the profile screen

### AI Chat Assistant
- Real-time OpenAI-powered fitness assistant with streaming responses
- Answers fitness, workout, nutrition, and health questions
- Modify your workout plan through natural language ("Add a leg day on Friday", "Remove calf raises from Tuesday", "Make my workouts harder")
- Full context of your active plan for personalized advice

### Workout Session Tracking
- Start, pause, resume, and complete workouts with a pause-aware timer
- Skip workouts with streak reset warning and same-day undo
- Session history with duration and status tracking
- All session data persisted to Firestore

### Home Screen
- Time-based greeting with progress stats (workouts, streak, calories)
- Today's workout card with live status indicators
- Full 7-day weekly schedule with rest day display
- Status badges: Completed, In Progress, Skipped, Rest Day

### Profile & Settings
- Edit fitness level and equipment preferences
- View current workout plan details
- Dark mode with full app theme support
- Notification preferences
- Help Center with FAQ
- Privacy Policy
- Workout history

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter (Dart) |
| Backend | Firebase (Auth, Firestore) |
| AI | OpenAI GPT-4o-mini |
| State Management | Provider + ChangeNotifier |
| Theme | Material 3 with light/dark mode |

---

## Architecture

```
lib/
  main.dart                    # App entry point, provider setup
  firebase_options.dart        # Firebase platform config
  models/
    user.dart                  # User model with Firestore serialization
    workout.dart               # Workout and Exercise models
    workout_plan.dart          # Workout plan model
    workout_session.dart       # Session tracking model
    chat_message.dart          # Chat message model
  services/
    auth_service.dart          # Firebase Auth + user profile CRUD
    workout_service.dart       # Plan management, session tracking
    ai_workout_service.dart    # OpenAI workout plan generation
    chat_service.dart          # OpenAI chat with plan modification
  screens/
    login_screen.dart          # Email/password login
    signup_screen.dart         # Account creation
    setup_screen.dart          # Fitness level + equipment selection
    home_screen.dart           # Dashboard with weekly schedule
    workout_detail_screen.dart # Workout timer and exercises
    workout_plan_screen.dart   # AI plan generation view
    ai_assistant_screen.dart   # Chat interface
    profile_screen.dart        # Settings and preferences
    main_navigation.dart       # Bottom navigation
  theme/
    app_theme.dart             # Light/dark themes + ThemeNotifier
    equipment_icons.dart       # Equipment icon mapping
  utils/
    pst_time.dart              # PST timezone utilities
```

---

## Getting Started

### Prerequisites

- Flutter SDK ^3.10.1
- Android Studio or VS Code with Flutter extension
- Firebase project configured
- OpenAI API key

### Setup

1. **Clone the repository**
   ```bash
   git clone https://github.com/NickBalint/COMP-490-Team-1.git
   cd COMP-490-Team-1
   ```

2. **Create your `.env` file** by copying the template and filling in real values:
   ```bash
   cp .env.example .env
   ```
   You'll need:
   - An OpenAI API key from [platform.openai.com](https://platform.openai.com/api-keys)
   - Firebase config values from [Firebase Console](https://console.firebase.google.com) → Project Settings → General → Your apps. Each platform (Web, Android, iOS) has its own API key and App ID.

3. **Download `google-services.json`** from Firebase Console → Project Settings → Your apps → Android → Download `google-services.json`. Place it at `android/app/google-services.json`. (For iOS, also download `GoogleService-Info.plist` and place it at `ios/Runner/GoogleService-Info.plist`.)

4. **Install dependencies**
   ```bash
   flutter pub get
   ```

5. **Run the app**
   ```bash
   flutter run
   ```

### Build

```bash
flutter build apk          # Android APK
flutter build ios           # iOS (requires macOS)
flutter run -d chrome       # Web
```

---

## Firebase Setup

- **Project ID:** `ifitnes`
- **Min Android SDK:** 23
- **Auth:** Email/password authentication
- **Firestore Schema:**
  ```
  users/{uid}
    - uid, email, fitnessLevel, equipment[], hasCompletedSetup
    - workoutsCompleted, streakDays, caloriesBurned
    - notificationsEnabled, darkModeEnabled

  users/{uid}/workoutPlans/{planId}
    - name, fitnessLevel, equipment[], isActive, source, workouts[]

  users/{uid}/workoutSessions/{sessionId}
    - planId, workoutId, workoutName, status, startedAt, completedAt
    - elapsedSeconds, caloriesBurn
  ```

---

## Team

**COMP 491 - Senior Design Project I**
Spring 2026 - Team 1

---

<p align="center">
  <img src="Glossy purple _iF_ app icon.png" alt="iFitness" width="48" height="48" />
  <br/>
  <sub>Built with Flutter, Firebase, and OpenAI</sub>
</p>
