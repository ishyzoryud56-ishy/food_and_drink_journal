# Manual & Automated Test Cases

| ID | Scenario | Input / Procedure | Expected Result | Status |
| --- | --- | --- | --- | --- |
| TC01 | Create meal with readable DB ID | Today → Add entry → Meal → *Chicken Rice* → 5★ → `550` kcal → Tag *Homemade* → Save | Listed on Today under Lunch; Firebase Console shows document `chicken-rice_<date>_<time>` under `users/<your-email>/entries` with `Synced` status. | Ready |
| TC02 | Quick water & HydrationRing | Today → Tap `+250 ml` button twice | `HydrationRing` updates by `+500 ml` and logs water entries under `Other`. | Ready |
| TC03 | Calendar Date Selector | Tap Calendar icon or `Journal` → `Select Date` → Choose a past date → Toggle `Month` view → Tap `Today` chip | Selected date highlights with meal/drink indicator dots and displays only that date's journal; `Today` resets to current date. | Ready |
| TC04 | Search, filter & sort | Journal → Enable `All Dates` → Filter `Favourites` + `4★+` → Sort `Highest calories` | Displays matching favourited 4–5★ entries ordered by calories descending. | Ready |
| TC05 | Update entry | Open an entry → Edit name & notes → Save | Retains the same Firestore document ID and updates changed fields only. | Ready |
| TC06 | Delete & Undo | Swipe an entry card left to delete → Tap `Undo` on SnackBar | Entry is removed and restored cleanly when `Undo` is tapped. | Ready |
| TC07 | Form validation | New entry → Leave name empty and enter `99999` in Calories → Tap `Save entry` | Validation messages block submission until fixed. | Ready |
| TC08 | Quick Shortcuts CRUD | Goals → `Add Shortcut` → *Morning Tea (250 ml)* → Save → Edit → Tap chip on Today → Delete | Full Create, Read, Update, 1-tap logging, and Delete work and sync with `presets`. | Ready |
| TC09 | Meal & Drink Ideas API | Ideas tab → Search `Pasta` in Meal Ideas (or `Tea` in Drink Ideas) → Tap `+` | Live HTTP `GET` returns recipes; tapping `+` pre-fills `New entry`. | Ready |
| TC10 | Offline sync & recovery | Turn off Wi-Fi/Data → Add a meal & open Ideas tab → Turn Wi-Fi/Data back on | Entry saves locally as `Pending sync`, Ideas shows offline fallback, and reconnecting updates entry status to `Synced`. | Ready |
