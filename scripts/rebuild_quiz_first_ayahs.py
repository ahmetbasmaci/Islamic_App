import json
import sqlite3
from pathlib import Path

DB_PATH = Path("assets/database/quran/mushaf_qiraat.db")
ALL_QURAN_PATH = Path("assets/database/quran/allQuran.json")
OUT_PATH = Path("assets/database/quran/first_ayahs_from_each_page.json")


def main():
    con = sqlite3.connect(DB_PATH)
    cur = con.cursor()

    # Load surah Arabic names from DB
    surah_names = {
        row[0]: row[1]
        for row in cur.execute("SELECT surah_number, name_ar FROM surahs").fetchall()
    }

    # Build exact full KFGQPC v18 text for every (surah, ayah) excluding ayah-end marker
    ayah_words: dict[tuple[int, int], list[str]] = {}
    for s, a, is_end, text in cur.execute(
        "SELECT surah_number, ayah_number, is_ayah_end, hafs_text FROM mushaf_words ORDER BY id"
    ):
        if is_end:
            continue
        ayah_words.setdefault((s, a), []).append(text)
    ayah_full_text = {k: " ".join(v).strip() for k, v in ayah_words.items()}

    # Build juz & numberInQuran lookup per (surah, ayah) from allQuran.json
    all_quran = json.loads(ALL_QURAN_PATH.read_text(encoding="utf-8"))
    juz_by_sa: dict[tuple[int, int], int] = {}
    num_in_quran_by_sa: dict[tuple[int, int], int] = {}
    for surah in all_quran:
        s_num = int(surah["number"])
        for ay in surah["ayahs"]:
            a_num = int(ay["numberInSurah"])
            juz_by_sa[(s_num, a_num)] = int(ay["juz"])
            num_in_quran_by_sa[(s_num, a_num)] = int(ay["numberInQuran"])

    # For every Mushaf page 1..604, find the first real (surah, ayah) word on that page
    # Prefer the first ayah that STARTS on this page (word_index_in_ayah == 1),
    # falling back to the very first ayah present on the page (e.g., long ayah continuation).
    juz_buckets: list[list[dict]] = [[] for _ in range(30)]

    for page_num in range(1, 605):
        start_row = cur.execute(
            """
            SELECT surah_number, ayah_number
            FROM mushaf_words
            WHERE page = ? AND is_ayah_end = 0 AND word_index_in_ayah = 1
            ORDER BY line_number, position_in_line
            LIMIT 1
            """,
            (page_num,),
        ).fetchone()

        if start_row is None:
            start_row = cur.execute(
                """
                SELECT surah_number, ayah_number
                FROM mushaf_words
                WHERE page = ? AND is_ayah_end = 0
                ORDER BY line_number, position_in_line
                LIMIT 1
                """,
                (page_num,),
            ).fetchone()

        assert start_row is not None, f"No words found on page {page_num}"
        s_num, a_num = int(start_row[0]), int(start_row[1])
        juz_num = juz_by_sa.get((s_num, a_num))
        assert juz_num is not None and 1 <= juz_num <= 30, f"Missing juz for {s_num}:{a_num}"

        full_text = ayah_full_text[(s_num, a_num)]
        surah_ar = surah_names.get(s_num, f"سورة {s_num}")
        if not surah_ar.startswith("سورة") and not surah_ar.startswith("سُورَة"):
            surah_ar = f"سورة {surah_ar}"

        bucket = juz_buckets[juz_num - 1]
        page_in_juz = len(bucket) + 1
        bucket.append(
            {
                "juz": juz_num,
                "page": page_in_juz,
                "mushafPage": page_num,
                "surahNumber": s_num,
                "numberInSurah": a_num,
                "numberInQuran": num_in_quran_by_sa.get((s_num, a_num), page_num * 100 + a_num),
                "surah": surah_ar,
                "surahName": surah_ar,
                "text": full_text,
            }
        )

    # Sanity verification across all 30 juz
    total_pages = sum(len(b) for b in juz_buckets)
    assert total_pages == 604, f"Expected 604 pages, got {total_pages}"

    OUT_PATH.write_text(
        json.dumps(juz_buckets, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Rebuilt {OUT_PATH} cleanly: 30 juz, {total_pages} pages total")
    print("Juz 1 page 5:", juz_buckets[0][4]["surah"], juz_buckets[0][4]["numberInSurah"], juz_buckets[0][4]["text"][:45])
    print("Juz 5 page 4:", juz_buckets[4][3]["surah"], juz_buckets[4][3]["numberInSurah"], juz_buckets[4][3]["text"][:45])
    print("Juz 30 len:", len(juz_buckets[29]), "first:", juz_buckets[29][0]["surah"], "last:", juz_buckets[29][-1]["surah"])


if __name__ == "__main__":
    main()
