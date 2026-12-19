# RepairTrack - offline-first repair shop app (Flutter)

Follows the approved proposal: Flutter + Dart, Clean Architecture, Drift (SQLite) on the
phone, Supabase online, flutter_bloc, get_it, connectivity_plus, Firebase App Distribution.

## Folder map (Clean Architecture)

```
lib/
  domain/          business rules - plain Dart
    entities.dart        RepairJob, Payment, JobStatus ...
    repositories.dart    interfaces (contracts)
    usecases.dart        CreateJob, ChangeStatus, AddPayment, GetReport ... (rules live here)
  data/            how data is stored / fetched
    local/database.dart  Drift tables (+ Outbox queue)
    remote/              Supabase calls
    *_repository_impl.dart   implement the domain interfaces
    sync_repository_impl.dart  PUSH outbox, PULL changes, conflict detection
  presentation/    screens (pages) + Cubits (BLoC state)
  injection.dart   get_it wiring
supabase/schema.sql    online database, RLS, tracking functions
test/                  unit tests for use cases
```

Dependency direction: presentation -> domain <- data. The domain imports neither Flutter,
Drift nor Supabase.

## 1. Backend (5 minutes)

1. Create a free project at supabase.com.
2. SQL Editor -> paste `supabase/schema.sql` -> Run.
3. Authentication -> Providers -> Email -> turn **Confirm email OFF** (so sign-up logs in at once).
4. Project Settings -> API: copy the **Project URL** and **anon public key** into
   `lib/core/config.dart`.

## 2. Create the Flutter project and drop the code in

```bash
flutter create --org com.repairtrack --project-name repairtrack repairtrack_app
cd repairtrack_app
```

Copy from this folder into `repairtrack_app`, replacing what exists:
`lib/`, `test/`, `pubspec.yaml`, `supabase/`, `docs/`, `README.md`.

Then:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # generates database.g.dart
flutter test                                               # unit tests
```

### Android settings (required for the release APK)

Open `android/app/src/main/AndroidManifest.xml`.

1. Inside `<manifest>` (above `<application>`) add:
   ```xml
   <uses-permission android:name="android.permission.INTERNET"/>
   <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
   ```
   (Without INTERNET the release APK cannot reach Supabase.)
2. In the existing `<queries>` block (create one if missing) add:
   ```xml
   <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
   <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="sms"/></intent>
   ```
3. In `android/app/build.gradle(.kts)` set `minSdk = 26` (Android 8.0, as in the proposal).

## 3. Run on your phone

Enable Developer options + USB debugging, plug in the phone:

```bash
flutter devices
flutter run
```

## 4. Build the APK

```bash
flutter build apk --release
```
File: `build/app/outputs/flutter-apk/app-release.apk`. Copy it to the phone and install, or
share it with testers (next section).

## 5. Give it to real users (required)

Easiest: **Firebase App Distribution** (as in the proposal)
1. console.firebase.google.com -> new project -> add Android app `com.repairtrack.repairtrack`.
2. App Distribution -> Get started -> upload `app-release.apk` -> add testers' emails -> Distribute.
3. Testers get an email with an install link.

Fallback: upload the APK to Google Drive and share the link.

## 6. Test the offline features (this is your demo)

1. Sign up two accounts: an **Owner** and a **Technician** (name = the technician name you type
   when creating a job).
2. Phone online: create a job -> banner turns green "everything synced" -> check the row in
   Supabase Table Editor.
3. Turn on **airplane mode**: banner turns orange "Offline". Create 2 jobs, change a status, add a
   payment. Everything works; banner shows "N changes waiting".
4. Turn airplane mode **off**: banner shows "Syncing..." then green. Rows appear in Supabase.
5. Customer tracking: log out -> "I'm a customer" -> type the job code.
6. Conflict demo: with phone A offline, edit a job's estimate. In Supabase Table Editor change the
   same job's `estimate` and set `version` to 5. Reconnect phone A: the job shows a red warning
   and the owner picks "Keep mine" or "Use server copy".

## 7. Collect feedback (Viva 2)

Give 3-5 shop owners or friends the APK and the form in `docs/FEEDBACK_FORM.md`
(copy the questions into a Google Form). Keep screenshots of the replies.

## Known limits (be honest in the viva)

- Role is chosen at sign-up (fine for a demo; production would let only the owner assign roles).
- Pull downloads all rows (Supabase returns max 1000 rows per request) - fine for one small shop.
- Android only; payments are recorded, not processed.
- Customer tracking and photo upload need internet.
