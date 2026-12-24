"""
Syncs ayah text in assets/database/quran/allQuran.json (and first_ayahs_from_each_page.json)
from the authentic King Fahd Complex (KFGQPC v18) Hafs text stored in
assets/database/quran/mushaf_qiraat.db (`mushaf_words`).

Why:
  allQuran.json previously contained Tanzil Unicode text with spaces before waqf
  marks (e.g. 'رَيْبَ ۛ فِيهِ ۛ'), which causes HarfBuzz + kfgqpc_hafs_v18.ttf to render
  a black dotted circle (U+25CC) under waqf signs in Search, Tafseer, Bookmarks,
  and Home cards. Syncing directly from mushaf_words ensures 100% identical
  KFGQPC v18 rendering across the entire app.
"""

import json
import os
import sqlite3

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(ROOT, "assets", "database", "quran", "mushaf_qiraat.db")
ALL_QURAN_PATH = os.path.join(ROOT, "assets", "database", "quran", "allQuran.json")
FIRST_AYAHS_PATH = os.path.join(ROOT, "assets", "database", "quran", "first_ayahs_from_each_page.json")


def load_kfgqpc_ayahs() -> tuple[dict[tuple[int, int], str], dict[tuple[int, int], int]]:
    conn = sqlite3.connect(DB_PATH)
    rows = conn.execute(
        """
        SELECT surah_number, ayah_number, page, hafs_text
        FROM mushaf_words
        WHERE is_ayah_end = 0
        ORDER BY surah_number ASC, ayah_number ASC, word_index_in_ayah ASC
        """
    ).fetchall()
    conn.close()

    grouped: dict[tuple[int, int], list[str]] = {}
    pages: dict[tuple[int, int], int] = {}
    for s_num, a_num, pg, word in rows:
        key = (int(s_num), int(a_num))
        grouped.setdefault(key, []).append(str(word))
        pages.setdefault(key, int(pg))

    return {k: " ".join(words).strip() for k, words in grouped.items()}, pages


def main() -> None:
    kfgqpc, ayah_pages = load_kfgqpc_ayahs()
    basmalah = kfgqpc[(1, 1)]
    print(f"Loaded {len(kfgqpc)} KFGQPC v18 ayahs from mushaf_qiraat.db.")

    # 1. Update allQuran.json (both exact KFGQPC text AND exact synchronized Madinah Mushaf page!)
    with open(ALL_QURAN_PATH, "r", encoding="utf-8") as f:
        surahs = json.load(f)

    updated = 0
    for surah in surahs:
        s_num = int(surah["number"])
        for ayah in surah["ayahs"]:
            a_num = int(ayah["numberInSurah"])
            if a_num == 0:
                ayah["text"] = basmalah
                if (s_num, 1) in ayah_pages:
                    ayah["page"] = ayah_pages[(s_num, 1)]
                updated += 1
            elif (s_num, a_num) in kfgqpc:
                ayah["text"] = kfgqpc[(s_num, a_num)]
                ayah["page"] = ayah_pages[(s_num, a_num)]
                updated += 1

    with open(ALL_QURAN_PATH, "w", encoding="utf-8") as f:
        json.dump(surahs, f, ensure_ascii=False, separators=(",", ":"))

    print(f"Updated {updated} ayah entries in allQuran.json.")

    # 2. Update first_ayahs_from_each_page.json (matched by page -> first ayah of that page)
    conn = sqlite3.connect(DB_PATH)
    first_by_page = {}
    for page, s_num, a_num in conn.execute(
        """
        SELECT page, surah_number, ayah_number
        FROM mushaf_words
        WHERE is_ayah_end = 0
        ORDER BY page ASC, line_number ASC, position_in_line ASC
        """
    ):
        p = int(page)
        if p not in first_by_page:
            first_by_page[p] = (int(s_num), int(a_num))
    conn.close()

    with open(FIRST_AYAHS_PATH, "r", encoding="utf-8") as f:
        juz_list = json.load(f)

    first_updated = 0
    for juz in juz_list:
        for ayah in juz:
            p = int(ayah.get("page", 0))
            key = first_by_page.get(p)
            if key and key in kfgqpc:
                ayah["text"] = kfgqpc[key]
                first_updated += 1

    with open(FIRST_AYAHS_PATH, "w", encoding="utf-8") as f:
        json.dump(juz_list, f, ensure_ascii=False, separators=(",", ":"))

    print(f"Updated {first_updated} entries in first_ayahs_from_each_page.json.")

    # 3. Verify zero space-before-waqf patterns remain in allQuran.json
    bad = 0
    for surah in surahs:
        for ayah in surah["ayahs"]:
            t = ayah["text"]
            for ch in "\u06D6\u06D7\u06D8\u06D9\u06DA\u06DB\u06DC":
                if f" {ch}" in t:
                    bad += 1
    print(f"Remaining spaced-waqf occurrences: {bad}")


if __name__ == "__main__":
    main()
