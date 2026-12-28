# RepairTrack

An offline-first repair shop management app built with Flutter. Shops can record and manage repair jobs without internet, and changes sync automatically when the connection returns.

## Features

- **Two staff roles:** shop owner and technician
- **Repair jobs:** customer details, device, fault, estimate, advance, photo and assigned technician
- **Status tracking:** Received → Diagnosing → Waiting approval → Repairing → Ready → Delivered
- **Payments:** record payments and see the remaining balance
- **Offline support:** work without internet, then sync automatically
- **Conflict handling:** the owner chooses between "Keep mine" and "Use server copy"
- **Customer tracking:** check status and approve the estimate using a tracking code, without logging in
- **Notifications:** tell the customer by SMS or WhatsApp that the device is ready
- **Reports:** daily and monthly jobs, collections and outstanding amounts

## Business rules

- Repair cannot start until the customer approves the estimate
- A device cannot be delivered while a balance is due
- A payment cannot be more than the remaining balance
- Technicians see only the jobs assigned to them

## Tech stack

| Purpose | Tool |
|---|---|
| UI | Flutter (Material 3) |
| State management | BLoC / Cubit |
| Local database | Drift (SQLite) |
| Backend | Supabase |
| Dependency injection | get_it |

## Architecture

The project follows Clean Architecture: `presentation → domain ← data`

```
lib/
  domain/        entities, repository interfaces, use cases
  data/          local database, Supabase calls, sync
  presentation/  screens and Cubits
  core/          config and helpers
supabase/        database schema and security policies
test/            unit tests for use cases
```

## Setup

1. Create a Supabase project and run `supabase/schema.sql` in the SQL Editor.
2. In Authentication, turn off **Confirm email**.
3. Add your project URL and anon key to `lib/core/config.dart`.

## Build the APK

Every push runs the **Build APK** workflow in GitHub Actions. It runs the tests, builds the app and uploads `repairtrack-apk` as a download.

To build on your own computer, create a Flutter project with `flutter create`, copy in `lib/`, `test/` and `pubspec.yaml`, then run:

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter build apk --release
```

For a local build, also add the internet permissions to `AndroidManifest.xml` and set `minSdk = 26`.

| | | |

**Course:** Mobile Computing, BSCS III-C, Air University
