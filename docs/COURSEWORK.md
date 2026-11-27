# CI6330 implementation and evidence notes
Use these notes to inspect and explain the implementation in your own report. They describe the source shipped with this package. Your actual backend, screenshots, manual results, real Git history, APK, presentation and video must come from your configured project.

## Architecture
The project uses a presentation layer, a Provider/ChangeNotifier state layer and a Firestore repository. The domain model and date-selection logic are separate from the screens.

```mermaid
flowchart TD
  A["Today, History and Weekly Summary"] --> J["Journal state"]
  B["Entry editor and details"] --> J
  J --> R["JournalRepository"]
  R --> F["Firestore client"]
  F --> C["Local persistent cache"]
  F --> S["Cloud Firestore"]
  S --> U["User-owned entries"]
```

| Location | Responsibility |
|---|---|
| lib/main.dart and screens/auth.dart | Initialise Firebase, identify the signed-in user and scope journal state/navigation to that account. |
| lib/data/entry.dart | Immutable entry data and local calendar-day/week calculations. |
| lib/data/journal_repository.dart | Subscribe, decode documents, create IDs and implement create, read, update and delete with the Firestore SDK. |
| lib/state/journal.dart | Propagate snapshot changes to Provider listeners, track writes and translate failures for the UI. |
| lib/screens | Today, calendar history, weekly summary, entry form and entry details. Screens sharing the navigation shell are implemented in home.dart. |
| lib/widgets/diary.dart | Reusable entry tile, illustrated journal cover and custom selectable seven-day strip. |
| firestore.rules | Enforce ownership, data types, permitted fields and length limits. |
| test and docs/TEST_CASES.md | Automated model/widget checks and manual end-to-end test scenarios. |

## API and stored data
Documents live at users/{uid}/entries/{entryId}. The authenticated Firebase SDK carries the user's credentials. Firebase Authentication supports account creation, login and logout. The mobile client uses Firestore's API through its SDK. To explain CRUD in the report, select the watch, save and delete methods in journal_repository.dart. Creation calls set on a newly allocated document ID. Read uses ordered snapshots. Edit calls update on the same document and sends only changed fields. Delete calls delete on the selected reference.

| Field | Type | Meaning |
|---|---|---|
| name | string | Required display name, trimmed in the form, maximum 80 characters |
| kind | string | Meal or Drink |
| occasion | string | Breakfast, Lunch, Dinner, Snack or Other |
| at | Firestore Timestamp | Entry date and time, displayed in the phone's local time zone |
| tag | string | Optional custom tag, up to 30 characters |
| notes | string | Optional tasting notes, up to 500 characters |
| id and pending | client model | Derived from document ID and snapshot metadata |

## Online and offline synchronisation
```mermaid
flowchart TD
  A["Save a validated entry"] --> B["Firestore local write queue"]
  B --> C["Listener updates the screen"]
  B --> D{"Server reachable?"}
  D -->|No| E["Keep pending on device"]
  E -->|Reconnect| F["Submit queued write"]
  D -->|Yes| F
  F --> G{"Rules accept write?"}
  G -->|Yes| H["Acknowledge and clear pending flag"]
  G -->|No| I["Roll back local change and show error"]
```

A cached snapshot can contain previously confirmed entries. The detail screen distinguishes Cached copy, Pending sync and Synced. Pending writes take priority over cache status. The client relies on Android Firestore persistence and reconnect retries. Updates send changed fields only. When two clients change the same field the last server-applied change wins. Updating a document that another client deleted fails and displays an error. The initial sign-in needs a network connection. An empty cache cannot display records that have never reached the device.

## Design and package choices
The cream background, dark olive text and orange highlights establish the diary's visual style. Meal and drink icons and text distinguish record types. A seven-day control combines date selection and entry indicators. The Summary screen lets users move from a daily count to those records. The Add action is available on Today and History. Attach wireframes and compare them with real screenshots of your final build.

Provider distributes the current user's journal state. firebase_core initialises the selected project, firebase_auth manages account sessions, and cloud_firestore provides persistent documents, snapshot listeners and queued offline writes. Flutter's material library provides navigation, form controls and date/time pickers. The citrus illustration uses CustomPainter.

## Report and submission checklist
1. Cover, contents, overview and features. Explain the audience and your own design decisions.
2. Architecture diagram, folder responsibilities and state management. Explain one interaction from tap to database and back.
3. Online/offline diagram and field table. Use small selected excerpts from the repository, state class and form.
4. Explain API operations, errors and package choices. Show wireframes and legible screenshots with captions.
5. Record observed tests, actual issues and fixes, and authentic progressive Git history. Cite your sources in Harvard format.
6. Conclude with outcomes and limitations you actually observed. Use Times New Roman, 16 pt main headings, 14 pt subheadings and 11 pt body, then export the report to PDF.
7. Appendix A links to the demo video, B to the release APK, C to the public source repo, D to the presentation, and E may hold extra evidence. Use Google Drive “Anyone with the link – Viewer” for APK and presentation. Check the links from a signed-out browser.
8. Include the required academic integrity declaration and accurately disclose the extent of AI assistance under “Acknowledgement of Generative AI (GAI) Contribution”, including generated code and documentation support. The brief reserves core creativity, analysis, reasoning and writing for the student and lists permitted AI uses. Confirm with your lecturer how generated implementation may be used before submitting this source as assessed work.
9. For the ten-minute presentation, cover your idea and features, architecture, APIs/packages/state, live online and offline demo, and code walkthrough. Use the current ELMS instructions for final packaging because the draft contains inconsistent individual/group wording.
