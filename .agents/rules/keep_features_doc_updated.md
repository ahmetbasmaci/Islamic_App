# Keep Features Catalog (`FEATURES.md`) Synchronized (Islamic_App)

- **Single Source of Truth:** `d:\Projects\Mobile\Islamic_App\FEATURES.md` is the living, Reel-ready master catalog of every user-facing feature in «زاد المؤمن» (`com.ahmet.zad_almumin`), used directly to plan and script Instagram Reels.
- **Mandatory Auto-Sync Trigger:** Whenever ANY user-facing feature is **added**, **materially modified** (e.g., new reciters, new Riwayah, new themes, changed limits/counts, new widgets, alarms, or major UX behavior changes), or **removed**, you MUST update `FEATURES.md` in the **same task** before finishing:
  1. Update the **فهرس الريلز السريع** table (add a new `R-XX` row for new features, update existing hook/screen notes when changed, or mark/remove deleted features).
  2. Update the matching detailed section with **code-verified exact numbers** (never guess or invent counts).
  3. Append a dated row to **سجل التعديلات على الميزات (Features Changelog)** (`YYYY-MM-DD | إضافة / تعديل / حذف | ...`).
- **Formatting Rule:** Keep `FEATURES.md` wrapped in `<div dir="rtl">` ... `</div>` with a blank line immediately after `<div dir="rtl">` and before `</div>`.
- **Commit Checklist:** When committing/pushing verified changes (under `auto_push_verified_changes.md`), include the updated `FEATURES.md` alongside the related code changes.
