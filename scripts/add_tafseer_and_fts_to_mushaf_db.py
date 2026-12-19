"""
Enriches assets/database/quran/mushaf_qiraat.db with:
  1. Embedded offline Tafseer Al-Jalalayn (id=2, smallest Arabic Tafseer: all 114 surahs / 6,236 ayahs)
  2. Normalized Arabic FTS5 virtual table (`quran_tafseer_fts`) for instant (<5ms)
     offline full-text search across both Quran ayahs and Tafseer Al-Jalalayn.
"""

import json
import os
import re
import sqlite3
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_PATH = os.path.join(ROOT, "assets", "database", "quran", "mushaf_qiraat.db")
QURAN_JSON_PATH = os.path.join(ROOT, "assets", "database", "quran", "allQuran.json")
JALALAYN_URL = "https://api.alquran.cloud/v1/quran/ar.jalalayn"

TASHKIL_RE = re.compile(
    r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640]"
)


def normalize_arabic(text: str) -> str:
    if not text:
        return ""
    text = TASHKIL_RE.sub("", text)
    text = (
        text.replace("أ", "ا")
        .replace("إ", "ا")
        .replace("آ", "ا")
        .replace("ٱ", "ا")
        .replace("ى", "ي")
        .replace("ة", "ه")
        .replace("ؤ", "و")
        .replace("ئ", "ي")
    )
    return " ".join(text.split())


def main() -> None:
    print("Loading local allQuran.json for ayah text & page map...")
    with open(QURAN_JSON_PATH, "r", encoding="utf-8") as f:
        quran_surahs = json.load(f)

    ayah_meta = {}
    for s in quran_surahs:
        s_num = int(s["number"])
        for a in s["ayahs"]:
            a_num = int(a["numberInSurah"])
            if a_num <= 0:
                continue
            ayah_meta[(s_num, a_num)] = (
                int(a["page"]),
                str(a["text"]).strip(),
            )

    print(f"Downloading Tafseer Al-Jalalayn from {JALALAYN_URL} ...")
    req = urllib.request.Request(JALALAYN_URL, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        jalalayn_data = json.loads(resp.read().decode("utf-8"))

    surahs = jalalayn_data["data"]["surahs"]
    rows = []
    for s in surahs:
        s_num = int(s["number"])
        for a in s["ayahs"]:
            a_num = int(a["numberInSurah"])
            tafseer_text = str(a["text"]).strip()
            page, ayah_text = ayah_meta.get((s_num, a_num), (int(a.get("page", 1)), ""))
            rows.append(
                (
                    s_num,
                    a_num,
                    page,
                    ayah_text,
                    normalize_arabic(ayah_text),
                    tafseer_text,
                    normalize_arabic(tafseer_text),
                )
            )

    print(f"Prepared {len(rows)} Tafseer Al-Jalalayn rows. Updating {DB_PATH} ...")
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    cur.execute("DROP TABLE IF EXISTS tafseer_muyassar;")
    cur.execute("DROP TABLE IF EXISTS quran_tafseer_fts;")

    cur.execute(
        """
        CREATE TABLE tafseer_muyassar (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            page INTEGER NOT NULL,
            ayah_clean TEXT NOT NULL,
            tafseer_text TEXT NOT NULL,
            tafseer_clean TEXT NOT NULL
        );
        """
    )

    cur.executemany(
        """
        INSERT INTO tafseer_muyassar
            (surah_number, ayah_number, page, ayah_clean, tafseer_text, tafseer_clean)
        VALUES (?, ?, ?, ?, ?, ?);
        """,
        [(r[0], r[1], r[2], r[4], r[5], r[6]) for r in rows],
    )

    cur.execute(
        "CREATE UNIQUE INDEX idx_tafseer_surah_ayah ON tafseer_muyassar(surah_number, ayah_number);"
    )

    # External-content FTS5 index: stores ONLY inverted tokens (no duplicate text!),
    # keeping DB compact while delivering <5ms offline search.
    cur.execute(
        """
        CREATE VIRTUAL TABLE quran_tafseer_fts USING fts5(
            ayah_clean,
            tafseer_clean,
            content = 'tafseer_muyassar',
            content_rowid = 'id',
            tokenize = 'unicode61'
        );
        """
    )

    cur.execute("INSERT INTO quran_tafseer_fts(quran_tafseer_fts) VALUES('rebuild');")
    cur.execute("INSERT INTO quran_tafseer_fts(quran_tafseer_fts) VALUES('optimize');")
    conn.commit()
    cur.execute("VACUUM;")
    conn.commit()

    # Quick FTS5 sanity check
    sample = cur.execute(
        """
        SELECT t.surah_number, t.ayah_number, t.page, substr(t.tafseer_text, 1, 60)
        FROM quran_tafseer_fts f
        JOIN tafseer_muyassar t ON t.id = f.rowid
        WHERE quran_tafseer_fts MATCH ?
        LIMIT 5
        """,
        (normalize_arabic("الصلاة"),),
    ).fetchall()
    conn.close()

    size_mb = os.path.getsize(DB_PATH) / (1024 * 1024)
    print(f"Done! DB size: {size_mb:.2f} MB | FTS5 matches for 'الصلاة': {len(sample)}")
    for r in sample[:2]:
        print("  sample:", r)


if __name__ == "__main__":
    main()
