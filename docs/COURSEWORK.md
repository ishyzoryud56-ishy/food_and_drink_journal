# CI6330 Implementation & Technical Report Notes

Use these notes to explain the architecture, data flow, API integration, and offline sync in your report and 10-minute presentation.

## 1. MVVM + Repository Architecture

The application separates responsibilities across **Models**, **Repositories & Services**, **Provider ViewModels**, and **Screens/Widgets**:

```mermaid
flowchart TD
  Screens["7 Functional Screens + Custom Widgets"] --> VM["JournalViewModel, DiscoveryViewModel & ThemeViewModel"]
  VM --> Repo["JournalRepository"]
  VM --> Api["FoodDiscoveryApiService"]
  Repo --> FS["Cloud Firestore + Local Offline Cache"]
  Api --> HTTP["TheMealDB & TheCocktailDB REST APIs"]
  Api --> Cache["In-Memory & Starter Offline Ideas Cache"]
```

| Folder | Responsibility |
| --- | --- |
| `lib/models/` | Immutable `Entry`, `EntryFilter`, `DaySummary`, `DailyGoals`, `QuickPreset`, `DiscoveredItem`, calendar helpers, and `buildReadableId`. |
| `lib/repositories/` | `JournalRepository` managing real-time snapshots and CRUD on `users/{email}/entries`, `presets`, and `settings/goals` with partial field-diff updates. |
| `lib/services/` | `FoodDiscoveryApiService` performing HTTPS `GET` calls via `package:http` with timeout/network error handling and offline fallback. |
| `lib/viewmodels/` | `JournalViewModel`, `DiscoveryViewModel`, and `ThemeViewModel` (`ChangeNotifier` with `Provider`). |
| `lib/widgets/` | Custom UI components: `DateSelectorBar` & `WeekStrip`, `HydrationRing` (`CustomPainter`), `WeeklyIntakeChart`, `DiaryCover` (`CitrusPainter`), `SyncStatusBanner`, and `EntryCard`. |
| `lib/screens/` | `TodayScreen`, `HistoryScreen`, `EntryEditorScreen`, `DetailScreen`, `AnalyticsScreen`, `DiscoverScreen`, `GoalsPresetsScreen`, `ShellScreen`, and `AuthScreen`. |
| `firestore.rules` | Enforces account ownership (`request.auth.token.email.lower() == userKey`) and validates field types and bounds. |

## 2. Readable Firestore Data Model

- **Parent User Document**: `users/{email}` stores `email`, `uid`, and `updatedAt` so user records appear clearly in Firebase Console.
- **Entry Document (`entries/{name-slug_yyyy-MM-dd_HHmmss}`)**:
  - `name` (1–80 chars), `kind` (`Meal`/`Drink`), `occasion` (`Breakfast`, `Lunch`, `Dinner`, `Snack`, `Other`), `at` (`Timestamp`), `rating` (1–5), `isFavorite` (`bool`), `calories` (0–10000), `volumeMl` (0–10000), `tag` (≤30 chars), `notes` (≤500 chars).
- **Quick Shortcut Document (`presets/{name-slug_yyyy-MM-dd_HHmmss}`)**:
  - `name`, `kind`, `occasion`, `tag`, `calories`, `volumeMl`, `createdAt`.
- **Daily Goals Document (`settings/goals`)**:
  - `waterTargetMl` (250–15000), `calorieTarget` (500–15000), `mealTarget` (1–12).

## 3. Online & Offline Synchronisation

```mermaid
flowchart TD
  A["Save validated entry, shortcut, or goal"] --> B["Firestore local cache & write queue"]
  B --> C["UI updates immediately via stream listener"]
  B --> D{"Internet connected?"}
  D -->|No| E["Marked as Pending sync on device"]
  E -->|Reconnect| F["Queued writes uploaded automatically"]
  D -->|Yes| F
  F --> G{"Rules accept write?"}
  G -->|Yes| H["Status updates to Synced"]
  G -->|No| I["Write rolled back & explainError shown"]
```
