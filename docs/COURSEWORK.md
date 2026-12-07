# CI6330 Coursework 2 — Architecture, API & Sync Reference Notes

Use these engineering notes alongside screenshots, wireframes, test logs, and Git history when preparing your final CI6330 technical report and 10-minute presentation.

## 1. MVVM + Repository Architecture

The application follows a layered **Model–View–ViewModel (MVVM) + Repository** architecture using `MultiProvider` and `ChangeNotifier` to separate presentation widgets, reactive state, external REST API services, and Cloud Firestore persistence.

```mermaid
flowchart TD
  subgraph Views["Presentation Layer (7 Functional Screens + Custom Widgets)"]
    S1["TodayScreen & HydrationGaugeRing"]
    S2["HistoryScreen & DateSelectorBar"]
    S3["EntryEditorScreen &DetailScreen"]
    S4["AnalyticsScreen & WeeklyIntakeChart"]
    S5["DiscoverScreen (REST Catalog)"]
    S6["GoalsPresetsScreen (Presets CRUD & Sync)"]
  end

  subgraph ViewModels["State Management Layer (Provider / ChangeNotifier)"]
    JVM["JournalViewModel"]
    DVM["DiscoveryViewModel"]
    TVM["ThemeViewModel"]
  end

  subgraph DataLayer["Data Access & Service Layer"]
    REPO["JournalRepository (JournalDataSource)"]
    API["FoodDiscoveryApiService (HTTP Client)"]
    DCACHE["Local JSON Disk Cache"]
  end

  subgraph Backends["Cloud & External Backends"]
    FS["Cloud Firestore + Local SQLite Offline Cache"]
    AUTH["Firebase Authentication"]
    REST["TheMealDB & TheCocktailDB HTTPS REST APIs"]
  end

  S1 & S2 & S3 & S4 & S6 --> JVM
  S5 & S3 --> DVM
  S1 & S6 --> TVM
  JVM --> REPO
  REPO --> FS
  AUTH --> JVM
  DVM --> API
  API --> REST
  API <--> DCACHE
```

| Folder / File | Responsibility |
| --- | --- |
| `lib/main.dart` & `screens/auth_screen.dart` | Initialise Firebase, configure `MultiProvider` (`ThemeViewModel`, `DiscoveryViewModel`), authenticate users, and scope `JournalViewModel` to the active `uid`. |
| `lib/theme/app_theme.dart` | Define Material 3 Light and Dark culinary botanical themes and semantic colour tokens. |
| `lib/models/` | Immutable `Entry`, `FlavourProfile`, `EntryFilter`, `DaySummary`, `DailyGoals`, `QuickPreset`, `DiscoveredItem`, and calendar grid utilities. |
| `lib/repositories/journal_repository.dart` | Implement Cloud Firestore CRUD across `entries`, `presets`, `bookmarks`, and `settings/goals`, including partial field-diff updates and snapshot metadata decoding. |
| `lib/services/food_discovery_api.dart` | Execute HTTPS `GET` calls via `package:http`, enforce 8-second timeouts, parse JSON payloads, and persist/restore offline JSON disk caches. |
| `lib/viewmodels/` | Manage reactive UI state, Date Selector state, multi-criteria filtering/sorting, hydration streaks, undo-delete recovery, and error translation (`explainError`). |
| `lib/widgets/` | Reusable custom controls: `DateSelectorBar` (Calendar Date Picker + expandable Month/Week grid), `FlavourRadarChart`, `HydrationGaugeRing`, `WeeklyIntakeChart`, `DiaryCover` (`CitrusPainter`), `SyncStatusBanner`, and `EntryCard`. |
| `lib/screens/` | Seven independent functional screens plus `AuthScreen` and `ShellScreen`. |
| `firestore.rules` | Enforce per-user isolation (`request.auth.uid == uid`) and strict field/range validation across all subcollections. |

## 2. Cloud Firestore Schema & Security Validation

User data is isolated under `users/{uid}`:

| Subcollection / Document | Key Fields & Constraints |
| --- | --- |
| `users/{uid}/entries/{entryId}` | `name` (1–80 chars), `kind` (`Meal`/`Drink`), `occasion`, `tag` (≤30), `venue` (≤60), `notes` (≤500), `at` (`Timestamp`), `rating` (1–5), `isFavorite` (`bool`), `calories` (0–10000), `volumeMl` (0–10000), `price` (0–100000), `flavour` (`sweet`, `savoury`, `spicy`, `rich`, `refreshing` each 0–5). |
| `users/{uid}/presets/{presetId}` | Reusable quick-log templates supporting full Create, Read, Update, and Delete (`name`, `kind`, `occasion`, `tag`, `venue`, `calories`, `volumeMl`, `price`, `notes`, `createdAt`). |
| `users/{uid}/bookmarks/{bookmarkId}` | Saved REST API recipes and drinks synced for offline reading. |
| `users/{uid}/settings/goals` | `waterTargetMl` (250–15000), `calorieTarget` (500–15000), `mealTarget` (1–12), `currency` (1–8 chars). |

## 3. Online & Offline Synchronisation Flow

```mermaid
flowchart TD
  A["User creates/edits entry, preset, or goal"] --> B["Client form validation"]
  B --> C["Firestore local persistent cache & write queue"]
  C --> D["Snapshot listener updates UI immediately (hasPendingWrites = true)"]
  C --> E{"Internet reachable?"}
  E -->|No| F["SyncStatusBanner shows Pending Sync; user continues offline"]
  F -->|Connection restored| G["Firestore SDK transmits queued mutations"]
  E -->|Yes| G
  G --> H{"firestore.rules validation passes?"}
  H -->|Yes| I["Server acknowledges write; status updates to Synced"]
  H -->|No| J["SDK rolls back rejected write & explainError notifies user"]
```

For external HTTP REST discovery (`FoodDiscoveryApiService`):
1. Online searches query `https://www.themealdb.com/api/json/v1/1/search.php` or `https://www.thecocktaildb.com/api/json/v1/1/search.php` via HTTPS `GET`.
2. Successful JSON responses are normalised into `DiscoveredItem` objects and cached in `fdj_discovery_cache_v2.json`.
3. On `SocketException`, `TimeoutException`, `ClientException`, or non-2xx HTTP status codes, the service automatically serves matching items from the local disk cache (`fromCache: true`) and displays an offline cache notice with a **Retry** action.

## 4. Third-Party Libraries Justification

| Package | Purpose & Selection Rationale |
| --- | --- |
| `firebase_core` | Initialises the connected `food-and-drink-journal` Firebase application on Android. |
| `firebase_auth` | Provides secure email/password registration, session persistence, and authentication streams. |
| `cloud_firestore` | Delivers real-time NoSQL document streams, offline SQLite persistence, automatic write queueing, and metadata flags (`isFromCache`, `hasPendingWrites`). |
| `provider` | Lightweight, official Flutter-recommended dependency injection and `ChangeNotifier` state propagation across the MVVM hierarchy. |
| `http` | Official Dart HTTP client used to perform REST API `GET` requests and inject `MockClient` instances during automated unit testing. |
| `intl` | Official Dart internationalisation package used for calendar month/day headers (`EEEE, d MMMM yyyy`, `MMMM yyyy`) and date formatting in the Date Selector. |
