# Manual acceptance tests
Use a test account on your configured Android build. Set the emulator's date and time correctly. Record your observed outcome, screenshot reference and status after each run. Tests below start with a clean journal unless the stated input uses an earlier record.

| ID | Scenario | Input or procedure | Expected result | Actual result / evidence | Status |
|---|---|---|---|---|---|
| TC01 | Create meal online | Today → Add entry → Meal → Chicken Rice → Lunch → Homemade → Save | Today lists the meal. Entry Details says Synced. One matching document exists in the account's entries collection. | — | Pending |
| TC02 | Create drink online | Add an Iced Coffee drink with tag Campus on today's date | It appears with the drink icon and Drink type in the app and kind = Drink in Firestore. | — | Pending |
| TC03 | Read entry | History → today → Chicken Rice | Details match TC01, including date, time, type, occasion and tag. | — | Pending |
| TC04 | Update | Edit Iced Coffee to Iced Latte | The existing document ID is retained. New name appears on Today and in Firestore. | — | Pending |
| TC05 | Delete and cancel | Delete Iced Latte → Keep, then repeat → Delete | Keep preserves it. Confirm removes it from the list and Firestore. | — | Pending |
| TC06 | Invalid input | Add a meal with a spaces-only name → Save | Name validation appears. No new record is created. | — | Pending |
| TC07 | Custom tag filter | Today add Milk Tea tagged Campus. In History select today and Homemade, then All tags | Only the Homemade meal appears with the filter. All tags also shows Milk Tea. | — | Pending |
| TC08 | Select calendar day | Add an entry for yesterday. Open History and select yesterday, using previous week if necessary | Correct day highlights, its entry dot appears, and the list excludes today's records. | — | Pending |
| TC09 | Weekly totals and drill-down | In an otherwise empty week add three meals and two drinks on known dates. Navigate Summary to that week and tap a day | Header reads 3 meals and 2 drinks. Each daily count matches the records. Tapping opens that date in History. | — | Pending |
| TC10 | Offline write and reconnection | With a signed-in, loaded journal, disconnect Wi-Fi and mobile data. Save Fruit Salad. Restore internet. | Entry is available locally and marked Pending sync. After acknowledgement it shows Synced with exactly one matching document in Firestore. | — | Pending |
| TC11 | Account separation | After synchronisation sign out. Register/sign in as a different user | Second account sees its own journal. Returning to the first restores its entries. | — | Pending |
| TC12 | Concurrent edits | Open one record for editing on two devices with the same user. Change tag on A and notes on B. Save sequentially and reconnect both | Both changes survive because each update submits changed fields only. For two changes to the same field, the last server-applied write wins. | — | Pending |
| TC13 | Failed login | Sign out after sync and enter a wrong password | The sign-in screen remains visible, shows an error and permits another attempt. | — | Pending |

For TC10 capture the pending entry, the same entry after sync, and its Firestore document. For TC04 capture the same document ID before and after the change. Never include a password in screenshots.
