# Food and Drink Journal

Food and Drink Journal is a Flutter mobile application for Android developed for **CI6330 Mobile Application Development** (Allocated Project Area: **2 – Food and Drink**). Users can log meals and drinks with ratings, calories, and drink volumes (`ml`), jump to any calendar date using the interactive **Date Selector**, track daily water and calorie goals, browse meal and drink ideas from online food/beverage APIs with offline fallback, and keep logging offline with automatic Cloud Firestore synchronisation.

## Functional Screens (7 Screens + Authentication)

| Screen | File | What You Can Do |
| --- | --- | --- |
| Sign In / Register | `lib/screens/auth_screen.dart` | Create an account or sign in with Firebase Authentication (Email/Password) and switch Light/Dark themes. |
| 1. Today | `lib/screens/today_screen.dart` | View today's `HydrationRing` and daily progress, log `+250 ml` / `+500 ml` water or saved Quick Shortcuts in 1 tap, pick another date, and browse today's meals and drinks by occasion. |
| 2. Journal History | `lib/screens/history_screen.dart` | Use the **Date Selector** (`Select Date` calendar picker, expandable **Week / Month calendar** with Meal & Drink dots, `<`/`>` navigation, and `Today` chip), search by text, filter (`All Dates`, `Meals`, `Drinks`, `Favourites`, `4★+`, Tag), and sort entries. |
| 3. Add / Edit Entry | `lib/screens/editor_screen.dart` | Choose Meal or Drink, enter a validated name, 1–5 star rating, favourite status, occasion, date & time, optional calories (`kcal`), drink amount (`ml`), tag, and notes. |
| 4. Entry Details | `lib/screens/detail_screen.dart` | Inspect full entry details and sync status (`Synced`, `Cached copy`, or `Pending sync`), **Log Again Today**, **Save Shortcut**, Edit, or Delete with Undo. |
| 5. Weekly Summary | `lib/screens/analytics_screen.dart` | Compare weekly meal and drink totals on `WeeklyIntakeChart`, inspect weekly water/calories, average rating, water streak, and top tags, or tap any day to open its journal. |
| 6. Meal & Drink Ideas | `lib/screens/discover_screen.dart` | Search meal and drink ideas via HTTPS `GET` (TheMealDB & TheCocktailDB) with offline cache fallback, view ingredients, and add an idea straight into your journal. |
| 7. Goals & Profile | `lib/screens/goals_presets_screen.dart` | Update daily water/calorie/meal targets, create/edit/delete Quick Shortcuts, switch Light/Dark/System theme, check sync status, and sign out safely. |

## Readable Cloud Firestore Structure

User folders and records use clean, human-readable document IDs in Cloud Firestore:
- `users/{user_email}` — Stores `{ email, uid, updatedAt }`
- `users/{user_email}/entries/{item-slug_yyyy-MM-dd_HHmmss}` — User journal entries
- `users/{user_email}/presets/{shortcut-slug_yyyy-MM-dd_HHmmss}` — Saved Quick Shortcuts
- `users/{user_email}/settings/goals` — Daily water, calorie, and meal goals

## Run & Build Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter emulators --launch Pixel_7
flutter run -d emulator-5554
```

Build the release APK:
```powershell
flutter build apk --release
```
