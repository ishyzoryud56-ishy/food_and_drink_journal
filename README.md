# Food and Drink Journal

Food and Drink Journal is a Flutter app for Android developed for CI6330 Mobile Application Development coursework. Users can record a meal or drink as it happens, find it later by date or tag, and see their weekly totals. Once signed in, they can keep logging entries offline and see when their changes reach Cloud Firestore.

## Screens

| Screen | What you can do |
| --- | --- |
| Today | Browse today's meals and drinks in time order and add a new entry. |
| Add Entry | Choose Meal or Drink, enter a name, set the date, time and occasion, and add an optional tag or tasting note. |
| Journal History | Use the custom seven-day calendar to select a date. Dots mark days with entries, and a tag filter narrows the list. |
| Entry Details | Read, edit or delete a record and check its sync status. |
| Weekly Summary | Compare meal and drink totals, then tap a day's count to open its entries. |

## Data and offline behaviour

The app uses **Firebase Authentication** for email/password accounts and **Cloud Firestore** for journal records. Each entry is stored at `users/{uid}/entries/{entryId}`. The supplied Firestore rules restrict access to the account owner and validate incoming records. **Provider** connects the screens to the journal state and its live Firestore listener.

First sign in online and open the journal. If the connection drops, cached entries remain available and new entries show **Pending sync**. After reconnection and server acknowledgement, Entry Details shows **Synced**. Editing sends only the fields that changed. If two devices edit the same field, the last server-applied write wins.

## Run on Android

1. Install Flutter with the Android toolchain and open the repository root in VS Code. This folder contains `pubspec.yaml`.
2. Follow the Windows setup guide to prepare the Android runner, enable Email/Password authentication, create the default Firestore database, configure FlutterFire for your Firebase project, and deploy the supplied rules. [Windows setup guide](SETUP.md)
3. Once configured, start an Android emulator or connect an Android phone. Run these commands from the project root:

   ```powershell
   flutter pub get
   flutter devices
   ```

4. Use the Android device ID from the list. For example, if the ID is `emulator-5554`, run:

   ```powershell
   flutter run -d emulator-5554
   ```

## Testing

Run the static analyser and the automated model and widget tests:

```powershell
flutter analyze
flutter test
```

The automated suite includes 10 checks covering date boundaries, tag filtering, calendar selection and form behaviour. The manual test plan contains 13 scenarios for a configured Android device, including backend CRUD, account separation and offline sync. [Manual test cases](docs/TEST_CASES.md)

To check offline sync yourself, sign in online, disconnect the device, and save an entry named **Fruit Salad**. Open its details and check for **Pending sync**. Reconnect, wait for **Synced**, and verify that exactly one matching document appears in your account's Firestore collection.

## Build the release APK

```powershell
flutter build apk --release
```

Flutter writes the Android package to `build/app/outputs/flutter-apk/app-release.apk`.

## Source layout

| Location | Contents |
| --- | --- |
| `lib/screens/` | Authentication, journal navigation, entry form and detail views |
| `lib/widgets/` | Custom calendar strip, journal cover and reusable entry tiles |
| `lib/state/` | Journal state, sync feedback and error handling |
| `lib/data/` | Entry model, date filters and Firestore repository |
| `firestore.rules` | Account ownership and field validation rules |
| `test/` | Automated Flutter tests |

For the architecture diagram, sync flow and field descriptions, see the [implementation notes](docs/COURSEWORK.md).
