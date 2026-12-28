# EduFlow - Offline-First LMS Student App

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20Riverpod-blue)](https://riverpod.dev)
[![Storage](https://img.shields.io/badge/Storage-SQLite%20%2B%20SecureStorage-003B57)](https://pub.dev/packages/sqflite)
[![Design](https://img.shields.io/badge/Design-Material%203-6750A4)](https://m3.material.io)

**EduFlow** is a production-grade, offline-first mobile application built with Flutter for online learning platforms. Designed specifically to solve real-world student challenges in environments with unstable internet connections, EduFlow ensures seamless course navigation, persistent lesson progress, local note-taking, and real-time synchronization.

---

## 🎯 Business Context & Problem Thinking

Students learning in developing regions or areas with flickering connectivity frequently experience lost progress, failed API requests, and interrupted study sessions. EduFlow addresses these pain points directly:

- **Zero Data Loss**: All user actions (lesson progress, note creations/edits, course completions) write to local SQLite storage immediately.
- **Offline Mutation Queue**: Mutations are stored in an idempotent outbox (`sync_outbox`) and flushed automatically when internet connectivity is restored.
- **Delta Cursor Synchronization**: Cursor-based differential sync pulls remote updates in atomic database transactions, preventing data corruption or stale overwrites.
- **Graceful Error Recovery**: Automatic token refreshing, playback URL re-fetching, user-friendly error banners, and full fallback offline support.

---

## 📱 Key Features & EduFlow UI/UX Design

The application implements the complete **EduFlow Material 3 UI/UX Design System**:

1. **Sign In (`01 / Sign In`)**:
   - Secure authentication with single-flight token refresh mutex.
   - Dynamic form validation with visual checkmark indicators.
   - Warm yellow `Offline Mode Enabled` pill badge and quick demo login pre-fill.

2. **Dashboard & Enrolled Courses (`02 / My Learning`)**:
   - Personalized user header with avatar and notification alert badge.
   - Real-time offline status indicator (`Offline • 2 changes saved`).
   - Deep blue **Continue Learning** hero card featuring a linear progress bar (`72%`) and white `Resume` pill button.
   - Enrolled courses list with emerald progress meters and wishlist bookmark icons.
   - Custom **Floating Pill Bottom Navigation Bar** (`Courses`, `Notes`, `Profile`).

3. **Course Details & Syllabus (`03 / Course Detail`)**:
   - Progress header card with circular percentage gauge (`72%`, `13 of 18 lessons completed`).
   - Connected **Vertical Syllabus Timeline**:
     - Completed modules (`✓` Emerald Green)
     - In-progress modules (`●` Accent Blue)
     - Upcoming locked modules (`🔒` Soft Gray)
   - Bottom `Resume Syllabus` primary action button.

4. **Lesson Player (`04 / Lesson Player`)**:
   - Module header (`Lesson 4: Component Architecture`).
   - Dark sleek video container with scrub controls, timestamp (`12:45 / 18:20`), and error recovery.
   - **Segmented Tab Switcher** (`Overview` | `Notes` | `Saved`).
   - Full-width Emerald Green `Mark Complete` button.
   - `Offline Note: Added 10 min ago` indicator badge.

5. **My Learning Notes (`05 / Notes`)**:
   - Real-time instant note search filter.
   - Category tags (`UI/UX Design` soft purple, `Python` soft blue, `General` soft green).
   - Card timestamps and status dot indicators.
   - Full CRUD operations with secure offline queueing.
   - Dark Navy pill Floating Action Button (`+ Add Note`).

6. **Real-time Notifications & WebSocket**:
   - `wss://jobs-task-api.bornocode.com/ws` listener for live `sync.changed` events and unread notification counts.

---

## 🏗️ Technical Architecture & Stack

```
lib/
├── app.dart                   # MaterialApp router configuration & lifecycle observers
├── main.dart                  # Application entry point & Riverpod ProviderScope
├── core/
│   ├── config/                # Environment variables & API base URLs
│   ├── di/                    # Dependency injection providers (Dio, Database, Storage)
│   ├── network/               # Dio HTTP client, AuthInterceptor, & API Exception mapping
│   ├── routing/               # GoRouter with authentication guards
│   ├── storage/               # SQLite Database (lms_student.db) & SecureStorage
│   ├── sync/                  # Outbox mutation queue, delta pull/push sync engine
│   ├── theme/                 # AppColors, typography, & Material 3 ThemeData
│   └── widgets/               # Reusable UI widgets (OfflineBannerPill, Loading, Error)
└── features/
    ├── auth/                  # Login view, models, repository, & AuthViewModel
    ├── courses/               # HomeView, CourseDetailView, models, & CoursesViewModel
    ├── lessons/               # LessonViewerView, VideoPlayer, & LessonViewModel
    ├── notes/                 # NotesView, search, note dialogs, & NotesViewModel
    └── notifications/         # NotificationsView & NotificationsViewModel
```

### Core Technologies:
- **Framework**: Flutter 3.x (Material 3)
- **State Management**: Riverpod (`AsyncNotifier`, `ProviderScope`)
- **Local Database**: `sqflite` (SQLite) with user-scoped data wiping on logout
- **Secure Storage**: `flutter_secure_storage` for JWT access and refresh tokens
- **Networking**: `dio` (with token refresh mutex), `web_socket_channel`
- **Routing**: `go_router`
- **Video Playback**: `video_player`

---

## 🌐 API & WebSocket Credentials

- **API Base URL**: `https://jobs-task-api.bornocode.com/api/v1`
- **WebSocket URL**: `wss://jobs-task-api.bornocode.com/ws`
- **API Documentation**: `https://jobs-task-api.bornocode.com/docs`

### Demo Test Accounts:
| Role | Email | Password |
| :--- | :--- | :--- |
| **Student** | `student@lms.test` | `password123` |
| **Instructor** | `instructor@lms.test` | `password123` |
| **Admin** | `admin@lms.test` | `password123` |

---

## 🛠️ Getting Started & Local Setup

### Prerequisites
- **Flutter SDK**: `^3.24.0` or higher
- **Dart SDK**: `^3.5.0`
- **JDK**: JDK 17 (for Android builds)

### Installation & Execution

1. **Clone the repository**:
   ```powershell
   git clone https://github.com/yourusername/lms_student_app.git
   cd lms_student_app
   ```

2. **Install dependencies**:
   ```powershell
   flutter pub get
   ```

3. **Run Static Analysis & Tests**:
   ```powershell
   flutter analyze
   flutter test
   ```

4. **Run the application**:
   ```powershell
   flutter run
   ```

5. **Build Release APK**:
   ```powershell
   flutter build apk --release
   ```
   *Output Location*: `build/app/outputs/flutter-apk/app-release.apk`

---

## 📄 License & Ownership

Developed for the **Borno Code Mobile App Developer Job Task**. All rights reserved © 2026.
