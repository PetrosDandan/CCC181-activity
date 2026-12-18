# QueueBites Flutter client

The Flutter app is in [`mobile/queuebites`](../mobile/queuebites). It uses the same PostgreSQL-backed `/api/v1` API as the web app. The mobile app creates a cafeteria ticket, saves its ticket ID locally, and refreshes the ticket status and position while the ticket page is open.

The client uses Flutter 3.50.3 or later. Install Flutter and add its `bin` directory to your Windows `PATH`, then verify it is available with `flutter --version`. Android builds also need Android SDK Platform 36 and Build-Tools 28.0.3; use Android Studio's SDK Manager and `flutter doctor --android-licenses` to complete Android setup. iOS builds require macOS and Xcode. The app does not store a student's name or email on the device; only the ticket ID is saved, using `shared_preferences`.

## Run locally

1. Start PostgreSQL, apply migrations, and seed services using the root README instructions.
2. Start Flask so an emulator or phone can reach the API. This API has no authentication; use a trusted network only:

   ```powershell
   flask --app app run --host 0.0.0.0
   ```

3. In a separate terminal, install packages and run on an Android emulator:

   ```powershell
   cd mobile\queuebites
   flutter pub get
   flutter run
   ```

The default Android emulator API address is `http://10.0.2.2:5000/api/v1`. The iOS simulator uses `http://127.0.0.1:5000/api/v1`. For a physical device, use the development computer's private LAN address:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:5000/api/v1
```

Replace the example address with the computer's actual address. The phone and computer must be on the same network, and Windows Firewall must allow the local development connection. Keep the API on a trusted network; the course API has no authentication.

The Android cleartext-HTTP exception is present in the debug manifest only. For a deployed build, configure the API to use HTTPS and remove the iOS local-network development permission if it is not needed.

## Tests

Run these commands from `mobile\queuebites`:

```powershell
flutter analyze
flutter test
```

Tests use a fake API and in-memory ticket store; they do not create or alter rows in PostgreSQL.
