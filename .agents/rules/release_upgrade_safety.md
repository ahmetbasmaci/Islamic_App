# Pre-Release Upgrade & Migration Safety Rule (Islamic_App)

Whenever modifying SQLite schemas (`DatabaseManager` / `zad-almumin.db` / `mushaf_qiraat.db`), `GetStorage` models, or releasing a new version of `Zad Al-Mumin`:

1. **Always Test the Existing-User Upgrade Path (`N-1 -> N`), Never Only Fresh Installs:**
   - Every `onUpgrade` DDL statement MUST be tested by executing the previous schema version (`N-1`) followed by the new upgrade statements (`N`) against a real SQLite engine before any commit or store release.
   - Never use blind string replacement on SQL DDL without checking idempotency (e.g., always use `DatabaseManager.ensureCreateTableIfNotExists`).
2. **Guard Concurrent Initialization:**
   - Any lazy singleton opening SQLite or storage from multiple simultaneous widgets (such as `FavoriteButton` lists on Azkar/Favorites) MUST share a single in-flight initialization `Future` (`_initFuture`) so `openDatabase` / `onUpgrade` cannot race concurrently.
3. **Backward-Compatible Local Storage Deserialization:**
   - Every newly added field on persisted models (`MarkedPage`, `KhatmahPlan`, `AppBackupService`, etc.) MUST default safely when reading older stored JSON payloads from previous app versions.
4. **Mandatory Pre-Publish Gate:**
   - Before uploading any release to Google Play or App Store Connect, verify `flutter analyze` (0 issues), full `flutter test` (including SQLite migration tests), and Gradle release compilation.
