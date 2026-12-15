# Driving Theory Mock Exam App

A real-time driving theory exam system with two Flutter apps sharing one Firebase backend:

- **Examiner app:** create categories, exams, and questions, and monitor candidates live.
- **Candidate app:** browse exams, take them with a timer, and view results.

## Tech stack

- Flutter (Dart)
- State management: flutter_bloc (Cubit)
- Backend: Firebase Auth and Cloud Firestore
- Navigation: go_router

## Project structure

```
lib/
├── main_examiner.dart / main_candidate.dart   # entry points (composition root)
├── app/                                       # app shells and routers
├── core/                                      # shared models, repository contracts, theme, widgets
└── features/                                  # one folder per feature, owned by one member
```

Rules:
- Features depend only on `core/`, never on another feature's `data/` or `cubit/` folder.
- Repository contracts live in `core/repositories` and change only with team agreement.
- Firebase implementations live in each owner's `data/` folder and are wired only in `main_*.dart`.
- Cubits never import `cloud_firestore` or `firebase_auth`.

## Team

| Member | Feature |
|---|---|
| 1 | Authentication and license categories |
| 2 | Exam and question management |
| 3 | Exam browsing and answering UI |
| 4 | Exam attempts and rules (owns `firebase_attempt_repository.dart`) |
| 5 | Live monitoring, results, and notifications |

## Getting started

1. Install Flutter and run `flutter doctor`.
2. Clone the repository and run `flutter pub get`.
3. Configure Firebase: `dart pub global activate flutterfire_cli`, then `flutterfire configure`. This regenerates `lib/firebase_options.dart`.
4. Run the examiner app with `flutter run -t lib/main_examiner.dart`.
5. Run the candidate app with `flutter run -t lib/main_candidate.dart`.

## Examiner push notifications

Exam completion pushes use FCM and the separately managed Cloudflare Worker in
[`notification-worker/README.md`](notification-worker/README.md). The Flutter
app stores Examiner-only device tokens and adds `notificationStatus: pending`
when a new attempt finishes. The Worker is not deployed automatically. Review
its setup, IAM, and 10 ms Workers Free CPU limit before deployment.

## Git workflow

- `main` is always runnable. Do not push to it directly.
- Create one branch per feature, for example `feature/auth` or `feature/attempts`.
- Open a pull request on GitHub and get one teammate's review before merging.
- Changes to `core/` need agreement from the whole team.
