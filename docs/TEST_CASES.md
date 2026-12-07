# Acceptance & Automated Test Cases

Record observed outcomes, screenshots, and status on your Android device or emulator alongside `flutter test` execution results.

| ID | Scenario | Input / Procedure | Expected Result | Status |
| --- | --- | --- | --- | --- |
| TC01 | Create enriched meal online | Today → Add entry → Meal → *Spiced Chicken Rice* → 5★ → 620 kcal → Venue *Campus Café* → Flavour Savoury 5, Spicy 4 → Save | Meal appears under Lunch on Today with 5 stars, `620 kcal`, palate pill, and `Synced` status in Entry Details. | Ready |
| TC02 | Quick hydration & animated ring | Today → Tap `+250 ml` button twice | `HydrationGaugeRing` animates to `+500 ml` progress and two hydration drink entries appear in today's journal. | Ready |
| TC03 | Date Selector calendar jump | Tap Calendar icon (or `Journal` tab → `Select Date`) → Pick any past date (e.g. 23 Nov 2026) → Toggle `Month` view | Month calendar grid highlights 23 Nov 2026 with meal/drink dots; journal summary and list show only records for 23 Nov 2026; tapping `Today` chip returns to current date. | Ready |
| TC04 | Search, multi-filter & sort | Journal tab → Toggle `All Dates` → Filter `Favourites` + `4★ & above` → Sort `Highest calories` | Only 4–5★ favourited items matching search text are listed in descending calorie order. | Ready |
| TC05 | Partial update & tasting radar | Open an existing entry → Edit → Add tasting notes and update price → Save | Existing Firestore document ID is retained; `FlavourRadarChart` and updated fields appear immediately. | Ready |
| TC06 | Swipe-to-delete with Undo | Swipe an entry card left to delete → Tap `Undo` on SnackBar | Entry disappears on swipe and is immediately restored to Firestore when `Undo` is tapped. | Ready |
| TC07 | Form validation boundaries | New entry → Leave name blank, enter `99999` in Calories → Tap `Save entry` | Form blocks submission and displays `'Enter a name for this entry.'` and `'Enter 0–10000 for calories.'`. | Ready |
| TC08 | Quick-Log Presets CRUD | Goals tab → `New Preset` → *Morning Oat Latte (300 ml, 130 kcal)* → Save → Edit name → Tap `Log now` on Today | Preset is created, updated, and logs a full drink entry in one tap; deleting removes it from Firestore. | Ready |
| TC09 | REST API discovery & auto-fill | Discover tab → Search `Chicken` in Meals API (or `Tea` in Drinks API) → Bookmark item → Tap `+` to Log to Journal | Live HTTPS `GET` returns recipes; bookmarking saves item under `Saved`; tapping `+` pre-fills `EntryEditorScreen`. | Ready |
| TC10 | Offline write, API cache & sync | Enable Airplane Mode → Add a new meal entry AND open Discover tab → Re-enable Wi-Fi/Data | `SyncStatusBanner` shows `Pending sync`; Entry Details reads `Pending sync`; Discover serves cached offline results; reconnecting clears pending badge to `Synced`. | Ready |
| TC11 | Weekly Insights drill-down | Insights tab → Review `WeeklyIntakeChart` and `Weekly Palate Balance` radar → Tap any weekday bar | Navigates directly to `Date Journal & History` with that exact calendar date selected. | Ready |
| TC12 | Multi-account isolation & theme | Goals tab → Switch to `Dark` theme → Sign out → Sign in with second account | Dark theme persists cleanly; second user only sees their own isolated Firestore records. | Ready |
