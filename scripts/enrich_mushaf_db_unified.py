"""
Enriches assets/database/quran/mushaf_qiraat.db with:
  1. `hadiths` table migrated from assets/database/hadith/allHadith.json
     so Home random Hadith lookup is O(1) SQLite without loading ~2MB JSON into RAM.
  2. `page_first_ayahs` table migrated from assets/database/quran/first_ayahs_from_each_page.json
     for instant lazy quiz queries.
"""

import json
import os
import sqlite3

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(ROOT, "assets", "database", "quran", "mushaf_qiraat.db")
HADITH_JSON = os.path.join(ROOT, "assets", "database", "hadith", "allHadith.json")
FIRST_AYAHS_JSON = os.path.join(
    ROOT, "assets", "database", "quran", "first_ayahs_from_each_page.json"
)


def main() -> None:
    size_before = os.path.getsize(DB_PATH) / (1024 * 1024)
    print(f"DB size before: {size_before:.2f} MB")

    with open(HADITH_JSON, "r", encoding="utf-8") as f:
        hadith_books = json.load(f)

    hadith_rows = []
    for book in hadith_books:
        book_name = str(book.get("bookName", book.get("name", ""))).strip()
        chapters = book.get("chaptars") or book.get("chapeters") or book.get("chapters") or book.get("chapter") or []
        for ch in chapters:
            chapter_name = str(ch.get("chapterName", ch.get("name", ""))).strip()
            for h in ch.get("hadiths", []):
                hadith_id = str(h.get("hadithId", h.get("id", ""))).strip()
                sanad = str(h.get("sanad", "")).strip()
                text = str(h.get("text", "")).strip()
                if text:
                    hadith_rows.append((book_name, chapter_name, hadith_id, sanad, text))

    with open(FIRST_AYAHS_JSON, "r", encoding="utf-8") as f:
        first_ayahs_by_juz = json.load(f)

    page_rows = []
    for juz_idx, juz_list in enumerate(first_ayahs_by_juz, start=1):
        for a in juz_list:
            page_rows.append(
                (
                    int(a.get("juz", juz_idx)),
                    int(a.get("page", 1)),
                    int(a.get("surahNumber", a.get("surah_number", 1))),
                    str(a.get("surahName", a.get("surah_name", ""))).strip(),
                    int(a.get("numberInSurah", a.get("number", 1))),
                    str(a.get("text", "")).strip(),
                )
            )

    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    cur.execute("DROP TABLE IF EXISTS hadiths;")
    cur.execute(
        """
        CREATE TABLE hadiths (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            book_name TEXT NOT NULL,
            chapter_name TEXT NOT NULL,
            hadith_number TEXT NOT NULL,
            sanad TEXT NOT NULL,
            text TEXT NOT NULL
        );
        """
    )
    cur.executemany(
        """
        INSERT INTO hadiths (book_name, chapter_name, hadith_number, sanad, text)
        VALUES (?, ?, ?, ?, ?);
        """,
        hadith_rows,
    )

    cur.execute("DROP TABLE IF EXISTS page_first_ayahs;")
    cur.execute(
        """
        CREATE TABLE page_first_ayahs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            juz INTEGER NOT NULL,
            page INTEGER NOT NULL,
            surah_number INTEGER NOT NULL,
            surah_name TEXT NOT NULL,
            ayah_number INTEGER NOT NULL,
            ayah_text TEXT NOT NULL
        );
        """
    )
    cur.executemany(
        """
        INSERT INTO page_first_ayahs
            (juz, page, surah_number, surah_name, ayah_number, ayah_text)
        VALUES (?, ?, ?, ?, ?, ?);
        """,
        page_rows,
    )
    cur.execute("CREATE INDEX idx_page_first_juz ON page_first_ayahs(juz, page);")

    conn.commit()
    cur.execute("VACUUM;")
    conn.commit()

    h_count = cur.execute("SELECT COUNT(*) FROM hadiths;").fetchone()[0]
    p_count = cur.execute("SELECT COUNT(*) FROM page_first_ayahs;").fetchone()[0]
    conn.close()

    size_after = os.path.getsize(DB_PATH) / (1024 * 1024)
    print(f"Inserted hadiths: {h_count}, page_first_ayahs: {p_count}")
    print(f"DB size after: {size_after:.2f} MB (delta: {size_after - size_before:+.2f} MB)")


if __name__ == "__main__":
    main()
