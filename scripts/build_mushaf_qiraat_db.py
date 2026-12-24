#!/usr/bin/env python3
"""
Builds the authentic 15-line Madinah Mushaf SQLite database (`mushaf_qiraat.db`)
combining:
  1. King Fahd Complex (KFGQPC) Hafs v18 (`hafsData_v18.json` + `hafs.18.ttf`)
  2. King Fahd Complex (KFGQPC) Shu'bah 'an 'Asim v8 (`ShoubaData08.json` + `shouba.8.ttf`)
  3. Exact 15-line word-to-line geometry from Quran.com v4 API (604 pages)

Designed for extensibility to future Qira'at / Riwayat (Warsh, Qalun, Duri, Susi, etc.).
"""

import concurrent.futures
import difflib
import json
import os
import re
import sqlite3
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS_QURAN_DIR = ROOT / "assets" / "database" / "quran"
ASSETS_FONTS_DIR = ROOT / "assets" / "fonts"
CACHE_DIR = Path(os.environ.get("MUSHAF_CACHE_DIR", str(ROOT / "build" / "mushaf_cache")))

HAFS_JSON_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/data/hafsData_v18.json"
SHOUBA_JSON_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/shouba/data/ShoubaData08.json"
HAFS_FONT_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/font/hafs.18.ttf"
SHOUBA_FONT_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/shouba/font/shouba.8.ttf"
QURAN_COM_PAGE_URL = "https://api.quran.com/api/v4/verses/by_page/{page}?mushaf=2&words=true&word_fields=line_number,page_number,text_uthmani&per_page=50"

HEADERS = {"User-Agent": "ZadAlMumin-MushafBuilder/1.0"}

# Arabic diacritics & Quranic marks regex for stripping harakat when classifying diffs
DIACRITICS_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
# Imalah / Ishmam / Tasheel / special Qira'at marks in KFGQPC fonts
QIRAAT_MARKS = {"\u06EA", "\u06EB", "\u06EC", "\u06E9", "\u065C", "\u0653", "\u0654", "\u0655"}
ARABIC_DIGITS_RE = re.compile(r"^[\u0660-\u0669\u06F0-\u06F9\u00A0\s]+$")


def download_file(url: str, dest: Path, retries: int = 3) -> Path:
    if dest.exists() and dest.stat().st_size > 0:
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    last_err = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=45) as resp:
                data = resp.read()
            dest.write_bytes(data)
            return dest
        except Exception as exc:
            last_err = exc
            time.sleep(1.5 * (attempt + 1))
    raise RuntimeError(f"Failed downloading {url}: {last_err}")


def fetch_page_layout(page: int) -> dict:
    cache_file = CACHE_DIR / "pages" / f"page_{page:03d}.json"
    if cache_file.exists():
        return json.loads(cache_file.read_text(encoding="utf-8"))
    url = QURAN_COM_PAGE_URL.format(page=page)
    last_err = None
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=30) as resp:
                raw = resp.read().decode("utf-8")
            parsed = json.loads(raw)
            cache_file.parent.mkdir(parents=True, exist_ok=True)
            cache_file.write_text(raw, encoding="utf-8")
            return parsed
        except Exception as exc:
            last_err = exc
            time.sleep(1.2 * (attempt + 1))
    raise RuntimeError(f"Failed fetching Quran.com page {page}: {last_err}")


def strip_diacritics(text: str) -> str:
    s = text.replace("ٱ", "ا").replace("أ", "ا").replace("إ", "ا").replace("آ", "ا")
    return DIACRITICS_RE.sub("", s)


def split_kfgqpc_words(aya_text: str) -> tuple[list[str], str]:
    """
    KFGQPC aya_text ends with a non-breaking space (\u00A0) followed by the Arabic-Indic ayah number glyph
    (e.g. '... ٱلرَّحِيمِ\u00A0١'). Separate the verse words from the ayah-end marker cleanly.
    """
    cleaned = aya_text.strip()
    parts = [p for p in re.split(r"[\s\u00A0]+", cleaned) if p]
    if parts and ARABIC_DIGITS_RE.match(parts[-1]):
        return parts[:-1], parts[-1]
    return parts, ""


def classify_diff(hafs_word: str, shubah_word: str) -> str:
    if any(ch in shubah_word for ch in QIRAAT_MARKS) and not any(ch in hafs_word for ch in QIRAAT_MARKS):
        return "imalah_mark"
    if any(ch in hafs_word for ch in QIRAAT_MARKS) and not any(ch in shubah_word for ch in QIRAAT_MARKS):
        return "imalah_mark"
    if strip_diacritics(hafs_word) == strip_diacritics(shubah_word):
        return "harakat"
    return "letters"


def generate_pronunciation_note(hafs_word: str, shubah_word: str, diff_cat: str) -> str:
    """
    Generates a concise, accurate 1-sentence Arabic pronunciation explanation
    comparing Shu'bah 'an 'Asim vs Hafs 'an 'Asim for each differing word.
    """
    h_plain = strip_diacritics(hafs_word)
    s_plain = strip_diacritics(shubah_word)

    # 1. Imalah (dotted circle below \u06EA in KFGQPC Shu'bah font)
    if "\u06EA" in shubah_word and "\u06EA" not in hafs_word:
        return f"يُميل شعبة الألف إمالةً كبرى نحو الياء ({shubah_word})، ويقرؤها حفص بالفتح ({hafs_word})."
    if "\u06EA" in hafs_word and "\u06EA" not in shubah_word:
        return f"يُميل حفص الألف ({hafs_word})، ويقرؤها شعبة بالفتح ({shubah_word})."

    # 2. Sakt (small high seen \u06DC in Hafs e.g. عوجا، مرقدنا، من راق، بل ران)
    if "\u06DC" in hafs_word and "\u06DC" not in shubah_word:
        return f"يسكت حفص سكتةً لطيفةً بلا تنفس ({hafs_word})، ويصلها شعبة من غير سكت ({shubah_word})."

    # 3. Well-known Farsh & Usul words of Shu'bah 'an 'Asim
    if "هز" in h_plain and ("ؤ" in s_plain or "ء" in s_plain or "\u0654" in shubah_word):
        return f"يقرأ شعبة بالهمز ({shubah_word}) بدل الواو، ويقرأ حفص بالواو ({hafs_word})."
    if "كف" in h_plain and ("ؤ" in s_plain or "ء" in s_plain):
        return f"يقرأ شعبة بإسكان الفاء وبالهمز ({shubah_word})، ويقرأ حفص بضم الفاء وبالواو ({hafs_word})."
    if "بيوت" in h_plain:
        return f"يقرأ شعبة بكسر الباء ({shubah_word})، ويقرأ حفص بضمّها ({hafs_word})."
    if "عيون" in h_plain:
        return f"يقرأ شعبة بكسر العين ({shubah_word})، ويقرأ حفص بضمّها ({hafs_word})."
    if "غيوب" in h_plain:
        return f"يقرأ شعبة بكسر الغين ({shubah_word})، ويقرأ حفص بضمّها ({hafs_word})."
    if "شيوخ" in h_plain:
        return f"يقرأ شعبة بكسر الشين ({shubah_word})، ويقرأ حفص بضمّها ({hafs_word})."
    if "جيوب" in h_plain:
        return f"يقرأ شعبة بكسر الجيم ({shubah_word})، ويقرأ حفص بضمّها ({hafs_word})."
    if "رضون" in h_plain or "رضوان" in h_plain:
        return f"يقرأ شعبة بضم الراء ({shubah_word})، ويقرأ حفص بكسرها ({hafs_word})."
    if "خطوت" in h_plain or "خطوات" in h_plain:
        return f"يقرأ شعبة بإسكان الطاء ({shubah_word})، ويقرأ حفص بضمّها ({hafs_word})."
    if "جبريل" in h_plain:
        return f"يقرأ شعبة بفتح الجيم والراء مع همزة مكسورة بلا ياء ({shubah_word})، ويقرأ حفص ({hafs_word})."
    if "ميكل" in h_plain or "ميكىل" in h_plain:
        return f"يقرأ شعبة بهمزة وياء مدّية ({shubah_word})، ويقرأ حفص بدون همز ولا ياء ({hafs_word})."
    if "تخذتم" in h_plain or "خذتم" in h_plain:
        return f"يُدغم شعبة الذال في التاء إدغاماً كاملاً فتُنطق تاءً مشدّدة ({shubah_word})، ويُظهرها حفص ({hafs_word})."
    if "لدنه" in h_plain:
        return f"يقرأ شعبة بإسكان الدال مع الإشمام وكسر النون والهاء ({shubah_word})، ويقرأ حفص ({hafs_word})."
    if "سدا" in h_plain:
        if "سُ" in shubah_word:
            return f"يقرأ شعبة بضم السين ({shubah_word})، ويقرأ حفص بفتحها ({hafs_word})."
        return f"يقرأ شعبة بفتح السين ({shubah_word})، ويقرأ حفص بضمّها ({hafs_word})."
    if "بني" in h_plain and ("يِّ" in shubah_word or "يِ" in shubah_word):
        return f"يقرأ شعبة بكسر الياء المشدّدة ({shubah_word})، ويقرأ حفص بفتحها ({hafs_word})."
    if "مكانت" in h_plain or "مكنت" in h_plain:
        return f"يقرأ شعبة بصيغة الجمع ({shubah_word})، ويقرأ حفص بالإفراد ({hafs_word})."

    # 4. Ya al-Idafah (final Ya with fatha vs sukun)
    if h_plain == s_plain and h_plain.endswith("ي"):
        if shubah_word.endswith("يَ") and not hafs_word.endswith("يَ"):
            return f"يقرأ شعبة بفتح ياء الإضافة وصلاً ({shubah_word})، ويقرؤها حفص بالإسكان ({hafs_word})."
        if hafs_word.endswith("يَ") and not shubah_word.endswith("يَ"):
            return f"يقرأ شعبة بإسكان ياء الإضافة ({shubah_word})، ويقرؤها حفص بالفتح وصلاً ({hafs_word})."

    # 5. Ghayb vs Khitab (ت... vs ي...)
    if len(h_plain) == len(s_plain) and len(h_plain) >= 3:
        if h_plain[0] == "ت" and s_plain[0] == "ي" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بياء الغيب ({shubah_word})، ويقرأ حفص بتاء الخطاب ({hafs_word})."
        if h_plain[0] == "ي" and s_plain[0] == "ت" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بتاء الخطاب ({shubah_word})، ويقرأ حفص بياء الغيب ({hafs_word})."
        if h_plain[0] == "ي" and s_plain[0] == "ن" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بنون العظمة ({shubah_word})، ويقرأ حفص بياء الغيب ({hafs_word})."
        if h_plain[0] == "ن" and s_plain[0] == "ي" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بياء الغيب ({shubah_word})، ويقرأ حفص بنون العظمة ({hafs_word})."

    # 6. Shaddah (تشديد / تخفيف)
    if h_plain == s_plain:
        h_shadda = hafs_word.count("\u0651")
        s_shadda = shubah_word.count("\u0651")
        if s_shadda > h_shadda:
            return f"يقرأ شعبة بالتشديد ({shubah_word})، ويقرأ حفص بالتخفيف ({hafs_word})."
        if h_shadda > s_shadda:
            return f"يقرأ شعبة بالتخفيف ({shubah_word})، ويقرأ حفص بالتشديد ({hafs_word})."
        return f"يقرأ شعبة ({shubah_word}) ويقرأ حفص ({hafs_word}) باختلاف في ضبط الحركات."

    # 7. General letter / hamza / qiraat difference
    if diff_cat == "imalah_mark":
        return f"يقرأ شعبة ({shubah_word}) بضبط الهمز أو العلامة، ويقرأ حفص ({hafs_word})."
    return f"يقرأ شعبة ({shubah_word}) بدل قراءة حفص ({hafs_word})."


def align_shubah_words(hafs_words: list[str], shubah_words: list[str]) -> list[str]:
    """
    Align Shu'bah words onto Hafs word indices so every Hafs word slot has its
    exact corresponding Shu'bah word (handling the rare 3 ayahs with merged/split words).
    """
    if len(hafs_words) == len(shubah_words):
        return shubah_words

    h_norm = [strip_diacritics(w) for w in hafs_words]
    s_norm = [strip_diacritics(w) for w in shubah_words]
    matcher = difflib.SequenceMatcher(None, h_norm, s_norm)
    aligned = list(hafs_words)

    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        if tag == "equal":
            for offset in range(i2 - i1):
                aligned[i1 + offset] = shubah_words[j1 + offset]
        elif tag == "replace":
            h_len = i2 - i1
            s_len = j2 - j1
            if h_len == s_len:
                for offset in range(h_len):
                    aligned[i1 + offset] = shubah_words[j1 + offset]
            elif h_len > 0 and s_len > 0:
                # Attach merged/expanded Shu'bah segment cleanly to the first slot
                aligned[i1] = " ".join(shubah_words[j1:j2])
                for idx in range(i1 + 1, i2):
                    aligned[idx] = ""
        elif tag == "delete":
            for idx in range(i1, i2):
                aligned[idx] = ""
        elif tag == "insert":
            target = min(i1, len(aligned) - 1)
            aligned[target] = (aligned[target] + " " + " ".join(shubah_words[j1:j2])).strip()

    return aligned


def map_words_to_page_lines(
    kfgqpc_words: list[str],
    ayah_end_marker: str,
    qcom_words: list[dict],
    fallback_page: int,
    fallback_line_start: int,
    fallback_line_end: int,
) -> list[tuple[int, int, str, bool]]:
    """
    Maps each KFGQPC word (plus the ayah-end ornament) onto its exact (page, line_number)
    from a single coherent 15-line Madinah Mushaf print (mushaf=2, 1405H).
    Returns list of (page_number, line_number, token_text, is_ayah_end).
    """
    q_word_locs = [
        (int(w.get("page_number", fallback_page)), int(w["line_number"]))
        for w in qcom_words
        if w.get("char_type_name") == "word"
    ]
    q_end_locs = [
        (int(w.get("page_number", fallback_page)), int(w["line_number"]))
        for w in qcom_words
        if w.get("char_type_name") == "end"
    ]
    end_loc = q_end_locs[-1] if q_end_locs else (q_word_locs[-1] if q_word_locs else (fallback_page, fallback_line_end))

    result: list[tuple[int, int, str, bool]] = []
    if len(q_word_locs) == len(kfgqpc_words):
        for (pg, line_no), word in zip(q_word_locs, kfgqpc_words):
            result.append((pg, line_no, word, False))
    elif q_word_locs and kfgqpc_words:
        # Proportional mapping when a standalone pause mark (وقف) shifted token count by 1
        q_len = len(q_word_locs)
        k_len = len(kfgqpc_words)
        for idx, word in enumerate(kfgqpc_words):
            mapped_idx = min(int(idx * q_len / k_len), q_len - 1)
            pg, line_no = q_word_locs[mapped_idx]
            result.append((pg, line_no, word, False))
    else:
        span = max(1, fallback_line_end - fallback_line_start + 1)
        k_len = max(1, len(kfgqpc_words))
        for idx, word in enumerate(kfgqpc_words):
            line_no = fallback_line_start + min(int(idx * span / k_len), span - 1)
            result.append((fallback_page, line_no, word, False))

    if ayah_end_marker:
        result.append((end_loc[0], end_loc[1], ayah_end_marker, True))
    return result


def build_database() -> None:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    ASSETS_QURAN_DIR.mkdir(parents=True, exist_ok=True)
    ASSETS_FONTS_DIR.mkdir(parents=True, exist_ok=True)

    print("[1/5] Downloading KFGQPC fonts (Hafs v18 & Shu'bah v8)...")
    download_file(HAFS_FONT_URL, ASSETS_FONTS_DIR / "kfgqpc_hafs_v18.ttf")
    download_file(SHOUBA_FONT_URL, ASSETS_FONTS_DIR / "kfgqpc_shouba_v8.ttf")

    print("[2/5] Downloading KFGQPC Hafs v18 & Shu'bah v8 JSON datasets...")
    hafs_path = download_file(HAFS_JSON_URL, CACHE_DIR / "hafsData_v18.json")
    shouba_path = download_file(SHOUBA_JSON_URL, CACHE_DIR / "ShoubaData08.json")

    hafs_data = json.loads(hafs_path.read_text(encoding="utf-8"))
    shouba_data = json.loads(shouba_path.read_text(encoding="utf-8"))
    assert len(hafs_data) == 6236 and len(shouba_data) == 6236, "Unexpected ayah count!"

    print("[3/5] Fetching exact 15-line Madinah Mushaf layout for all 604 pages...")
    pages_qcom: dict[int, dict] = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as pool:
        future_map = {pool.submit(fetch_page_layout, p): p for p in range(1, 605)}
        done = 0
        for fut in concurrent.futures.as_completed(future_map):
            p = future_map[fut]
            pages_qcom[p] = fut.result()
            done += 1
            if done % 100 == 0 or done == 604:
                print(f"      Fetched {done}/604 pages...")

    # Index Quran.com words by (surah, ayah), stamping the exact page `p` from by_page/{p}
    # so page_number and line_number are 100% guaranteed to come from the same Madinah Mushaf print.
    qcom_by_verse: dict[tuple[int, int], tuple[int, list[dict]]] = {}
    for p in range(1, 605):
        for v in pages_qcom[p].get("verses", []):
            surah_s, ayah_s = v["verse_key"].split(":")
            key = (int(surah_s), int(ayah_s))
            stamped_words = []
            for w in v.get("words", []):
                w_copy = dict(w)
                # Always stamp `p` (from by_page/{p}) because Quran.com's `w["line_number"]`
                # belongs strictly to Mushaf v1 page `p`, whereas `w["page_number"]` can reflect v2.
                w_copy["page_number"] = p
                stamped_words.append(w_copy)
            if key in qcom_by_verse:
                qcom_by_verse[key][1].extend(stamped_words)
            else:
                qcom_by_verse[key] = (p, stamped_words)

    print("[4/5] Aligning Hafs & Shu'bah words onto 15-line SQLite schema...")
    db_path = ASSETS_QURAN_DIR / "mushaf_qiraat.db"
    if db_path.exists():
        db_path.unlink()

    conn = sqlite3.connect(str(db_path))
    cur = conn.cursor()

    cur.executescript("""
        PRAGMA journal_mode = OFF;
        PRAGMA synchronous = OFF;

        CREATE TABLE metadata (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );

        CREATE TABLE surahs (
            surah_number INTEGER PRIMARY KEY,
            name_ar TEXT NOT NULL,
            name_en TEXT NOT NULL,
            start_page INTEGER NOT NULL,
            ayah_count INTEGER NOT NULL
        );

        CREATE TABLE mushaf_lines (
            page INTEGER NOT NULL,
            line_number INTEGER NOT NULL,
            line_type TEXT NOT NULL, -- 'surah_header', 'basmalah', 'ayah'
            surah_number INTEGER NOT NULL,
            is_centered INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (page, line_number)
        );

        CREATE TABLE mushaf_words (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            page INTEGER NOT NULL,
            line_number INTEGER NOT NULL,
            position_in_line INTEGER NOT NULL,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            word_index_in_ayah INTEGER NOT NULL,
            is_ayah_end INTEGER NOT NULL DEFAULT 0,
            hafs_text TEXT NOT NULL,
            shubah_text TEXT, -- NULL when identical to hafs_text
            diff_category TEXT, -- NULL | 'letters' | 'harakat' | 'imalah_mark'
            pronunciation_note TEXT -- 1-sentence Arabic pronunciation explanation
        );

        CREATE TABLE ayah_diffs (
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            page INTEGER NOT NULL,
            juz INTEGER NOT NULL,
            hafs_ayah TEXT NOT NULL,
            shubah_ayah TEXT NOT NULL,
            diff_count INTEGER NOT NULL,
            PRIMARY KEY (surah_number, ayah_number)
        );

        CREATE INDEX idx_words_page_line ON mushaf_words(page, line_number, position_in_line);
        CREATE INDEX idx_words_surah_ayah ON mushaf_words(surah_number, ayah_number);
        CREATE INDEX idx_diffs_page ON ayah_diffs(page);
    """)

    cur.executemany(
        "INSERT INTO metadata(key, value) VALUES (?, ?)",
        [
            ("schema_version", "2"),
            ("total_pages", "604"),
            ("lines_per_page", "15"),
            ("primary_riwayah", "hafs_asim"),
            ("secondary_riwayat", "shubah_asim"),
            ("source", "KFGQPC Hafs v18 + Shouba v8 + Madinah 15-line Layout"),
        ],
    )

    surah_meta: dict[int, list] = {}
    # page -> line_number -> (line_type, surah_number, is_centered)
    page_lines: dict[int, dict[int, tuple[str, int, int]]] = {p: {} for p in range(1, 605)}
    # page -> line_number -> list of word tuples
    line_word_buckets: dict[tuple[int, int], list[tuple]] = {}

    total_word_diffs = 0
    total_ayah_diffs = 0

    for h, s in zip(hafs_data, shouba_data):
        surah_no = int(h["sora"])
        ayah_no = int(h["aya_no"])
        fallback_page = int(h["page"])
        juz = int(h["jozz"])
        line_start = int(h["line_start"])
        line_end = int(h["line_end"])

        h_words, h_end = split_kfgqpc_words(h["aya_text"])
        s_words, s_end = split_kfgqpc_words(s["aya_text"])
        aligned_s = align_shubah_words(h_words, s_words)

        qcom_entry = qcom_by_verse.get((surah_no, ayah_no))
        qcom_page = qcom_entry[0] if qcom_entry else fallback_page
        qcom_words = qcom_entry[1] if qcom_entry else []
        mapped_tokens = map_words_to_page_lines(
            h_words, h_end, qcom_words, qcom_page, line_start, line_end
        )
        ayah_start_page = mapped_tokens[0][0] if mapped_tokens else qcom_page

        if surah_no not in surah_meta:
            surah_meta[surah_no] = [h["sora_name_ar"], h["sora_name_en"], ayah_start_page, 0]
        surah_meta[surah_no][3] += 1

        # Register Surah header & Basmalah lines before ayah 1 using the exact ayah_start_page
        if ayah_no == 1:
            first_ayah_page = mapped_tokens[0][0] if mapped_tokens else ayah_start_page
            first_ayah_line = mapped_tokens[0][1] if mapped_tokens else line_start
            if surah_no == 1:
                if first_ayah_line > 1:
                    page_lines[first_ayah_page][first_ayah_line - 1] = ("surah_header", surah_no, 1)
            elif surah_no == 9:
                # Surah At-Tawbah has NO Basmalah
                if first_ayah_line > 1:
                    page_lines[first_ayah_page][first_ayah_line - 1] = ("surah_header", surah_no, 1)
                elif first_ayah_page > 1 and 15 not in page_lines[first_ayah_page - 1]:
                    page_lines[first_ayah_page - 1][15] = ("surah_header", surah_no, 1)
            else:
                if first_ayah_line >= 3:
                    page_lines[first_ayah_page][first_ayah_line - 2] = ("surah_header", surah_no, 1)
                    page_lines[first_ayah_page][first_ayah_line - 1] = ("basmalah", surah_no, 1)
                elif first_ayah_line == 2:
                    page_lines[first_ayah_page][1] = ("basmalah", surah_no, 1)
                    if first_ayah_page > 1 and 15 not in page_lines[first_ayah_page - 1]:
                        page_lines[first_ayah_page - 1][15] = ("surah_header", surah_no, 1)
                elif first_ayah_line == 1 and first_ayah_page > 1:
                    if 14 not in page_lines[first_ayah_page - 1] and 15 not in page_lines[first_ayah_page - 1]:
                        page_lines[first_ayah_page - 1][14] = ("surah_header", surah_no, 1)
                        page_lines[first_ayah_page - 1][15] = ("basmalah", surah_no, 1)

        ayah_diff_count = 0
        word_idx = 0
        for tok_page, line_no, token_text, is_end in mapped_tokens:
            # Ensure ayah line entry exists on the exact page of this token
            is_centered = 1 if tok_page in (1, 2) else 0
            page_lines[tok_page].setdefault(line_no, ("ayah", surah_no, is_centered))

            shubah_token = None
            diff_cat = None
            pronunciation_note = None
            if not is_end:
                s_word = aligned_s[word_idx] if word_idx < len(aligned_s) else token_text
                if s_word != token_text:
                    shubah_token = s_word
                    diff_cat = classify_diff(token_text, s_word)
                    pronunciation_note = generate_pronunciation_note(token_text, s_word, diff_cat)
                    ayah_diff_count += 1
                    total_word_diffs += 1
                curr_word_idx = word_idx
                word_idx += 1
            else:
                curr_word_idx = word_idx

            bucket = line_word_buckets.setdefault((tok_page, line_no), [])
            bucket.append((
                tok_page,
                line_no,
                len(bucket),
                surah_no,
                ayah_no,
                curr_word_idx,
                1 if is_end else 0,
                token_text,
                shubah_token,
                diff_cat,
                pronunciation_note,
            ))

        if ayah_diff_count > 0:
            total_ayah_diffs += 1
            cur.execute(
                """
                INSERT INTO ayah_diffs(surah_number, ayah_number, page, juz, hafs_ayah, shubah_ayah, diff_count)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (surah_no, ayah_no, ayah_start_page, juz, h["aya_text"].strip(), s["aya_text"].strip(), ayah_diff_count),
            )

    # Insert surahs
    cur.executemany(
        "INSERT INTO surahs(surah_number, name_ar, name_en, start_page, ayah_count) VALUES (?, ?, ?, ?, ?)",
        [(sn, v[0], v[1], v[2], v[3]) for sn, v in sorted(surah_meta.items())],
    )

    # Insert lines
    line_rows = []
    for p in range(1, 605):
        for ln, (ltype, sn, centered) in sorted(page_lines[p].items()):
            line_rows.append((p, ln, ltype, sn, centered))
    cur.executemany(
        "INSERT OR REPLACE INTO mushaf_lines(page, line_number, line_type, surah_number, is_centered) VALUES (?, ?, ?, ?, ?)",
        line_rows,
    )

    # Insert words
    word_rows = []
    for key in sorted(line_word_buckets.keys()):
        word_rows.extend(line_word_buckets[key])
    cur.executemany(
        """
        INSERT INTO mushaf_words(
            page, line_number, position_in_line, surah_number, ayah_number,
            word_index_in_ayah, is_ayah_end, hafs_text, shubah_text, diff_category,
            pronunciation_note
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        word_rows,
    )

    conn.commit()

    # STRICT INTEGRITY GATE: Verify 0 ordering anomalies across all 604 pages & all 6,236 ayahs
    verify_rows = cur.execute(
        """
        SELECT page, line_number, position_in_line, surah_number, ayah_number, word_index_in_ayah
        FROM mushaf_words
        ORDER BY page ASC, line_number ASC, position_in_line ASC
        """
    ).fetchall()
    prev_key = (0, 0, -1)
    anomalies = []
    seen_ayahs = set()
    seen_pages = set()
    for pg, ln, pos, sn, an, wi in verify_rows:
        curr_key = (sn, an, wi)
        if curr_key < prev_key:
            anomalies.append((pg, ln, pos, prev_key, curr_key))
        prev_key = curr_key
        seen_ayahs.add((sn, an))
        seen_pages.add(pg)

    assert len(seen_ayahs) == 6236, f"Expected 6236 ayahs, got {len(seen_ayahs)}"
    assert len(seen_pages) == 604, f"Expected 604 pages, got {len(seen_pages)}"
    assert len(anomalies) == 0, f"Found {len(anomalies)} ordering anomalies! First 5: {anomalies[:5]}"

    cur.execute("VACUUM")
    conn.close()

    size_mb = db_path.stat().st_size / (1024 * 1024)
    print(f"[5/5] Done! Created {db_path} ({size_mb:.2f} MB)")
    print(f"      Total lines: {len(line_rows)}, Total tokens: {len(word_rows)}")
    print(f"      Ayahs with Hafs/Shu'bah diffs: {total_ayah_diffs}, Word-level diffs: {total_word_diffs}")


if __name__ == "__main__":
    build_database()
