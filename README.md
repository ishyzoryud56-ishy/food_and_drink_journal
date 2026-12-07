# Food and Drink Journal (v2.0)

Food and Drink Journal is an enriched Flutter application for Android developed for **CI6330 Mobile Application Development** (Allocated Project Area: **2 – Food and Drink**). Users can record meals and drinks with 5-axis sensory tasting profiles, track daily hydration (`ml`) and energy (`kcal`) goals, jump to any date using an interactive Calendar Date Selector, explore real meals and beverages over HTTP REST APIs with offline disk caching, and seamlessly log changes offline with automatic Cloud Firestore synchronisation.

## Functional Screens (7 Independent Screens + Authentication)

| Screen | File | Core Capabilities |
| --- | --- | --- |
| Authentication | `lib/screens/auth_screen.dart` | Email/password registration and login via Firebase Authentication with input validation and Light/Dark theme preview. |
| 1. Today Dashboard | `lib/screens/today_screen.dart` | Animated dual-ring `HydrationGaugeRing`, daily hydrationstreak badge, `+250 ml` / `+500 ml` quick-water actions, 1-tap Quick-Log Presets, quick Date Picker jump, and occasion-grouped timeline. |
| 2. Date Journal & History | `lib/screens/history_screen.dart` | Interactive `DateSelectorBar` (`Select Date` calendar picker, expandable **Week / Month Calendar Grid** with Meal & Drink dots, `<`/`>` day & period steppers, `Today` reset chip), live keyword search, multi-filters (`All Dates`, `Meals`, `Drinks`, `Favourites`, `4★+`, Tag), and sort options. |
| 3. Entry Editor | `lib/screens/editor_screen.dart` | Validated create/update form for Meal/Drink, **API Lookup** bottom sheet auto-fill, 1–5 star rating, favourite toggle, occasion, date & time pickers, calories (`kcal`), hydration (`ml`), cost, venue, custom tags, and live `FlavourRadarChart` sliders. |
| 4. Entry Details | `lib/screens/detail_screen.dart` | Visual header, real-time Cloud Firestore sync metadata (`Synced` / `Cached copy` / `Pending sync`), nutrition/hydration metrics, 5-axis `FlavourRadarChart`, **Log Again Today**, **Save Preset**, Edit, and Delete with Undo. |
| 5. Weekly Insights | `lib/screens/analytics_screen.dart` | Weekly KPI cards, interactive custom `WeeklyIntakeChart` (Meals vs Drinks + hydration goal droplets with 1-tap drill-down to any date), weekly average `FlavourRadarChart`, and top tags/venues ranking. |
| 6. Discover (REST API) | `lib/screens/discover_screen.dart` | Live HTTPS `GET` integration with **TheMealDB** and **TheCocktailDB** REST APIs, automatic local JSON disk cache fallback when offline, Firestore-synced offline bookmarks, ingredient viewer, and 1-tap **Log to Journal**. |
| 7. Goals, Presets & Sync | `lib/screens/goals_presets_screen.dart` | Edit daily hydration/calorie/meal targets, full CRUD manager for reusable Quick-Log Presets, Material 3 Light/Dark/System theme selector, Offline Sync Queue Inspector, and safe Sign Out. |

## Architecture & Data Flow (MVVM + Repository)

- **`lib/models/`**: Immutable domain entities (`Entry`, `FlavourProfile`, `EntryFilter`, `DaySummary`, `DailyGoals`, `QuickPreset`, `DiscoveredItem`) and pure calendar calculations.
- **`lib/repositories/`**: `JournalRepository` implementing `JournalDataSource` over Cloud Firestore (`users/{uid}/entries`, `presets`, `bookmarks`, and `settings/goals`) with field-level diff updates (`doc.update`) and offline write metadata.
- **`lib/services/`**: `FoodDiscoveryApiService` handling HTTP `GET` requests, timeouts, JSON parsing, and two-tier offline JSON disk caching.
- **`lib/viewmodels/`**: `JournalViewModel`, `DiscoveryViewModel`, and `ThemeViewModel` (`Provider` / `ChangeNotifier`).
- **`lib/widgets/`**: Custom components including `DateSelectorBar`, `WeekStrip`, `FlavourRadarChart` (`CustomPainter`), `HydrationGaugeRing` (`CustomPainter`), `WeeklyIntakeChart`, `DiaryCover` (`CitrusPainter`), `SyncStatusBanner`, and `EntryCard`.
- **`firestore.rules`**: Enforces account ownership and server-side schema/range validation across `entries`, `presets`, `bookmarks`, and `settings`.

## Run & Verify

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <device_id>
```

To build the release APK deliverable:

```powershell
flutter build apk --release
```
