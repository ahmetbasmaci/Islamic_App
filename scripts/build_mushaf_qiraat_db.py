#!/usr/bin/env python3
"""
Builds the authentic 15-line Madinah Mushaf SQLite database (`mushaf_qiraat.db`)
combining FOUR official King Fahd Glorious Quran Printing Complex (KFGQPC) Riwayat:
  1. Hafs 'an 'Asim v18 (`hafsData_v18.json` + `hafs.18.ttf`)
  2. Shu'bah 'an 'Asim v8 (`ShoubaData08.json` + `shouba.8.ttf`)
  3. Warsh 'an Nafi' v10 (`warshData_v10.json` + `warsh.10.ttf`)
  4. Qalun 'an Nafi' v10 (`QaloonData_v10.json` + `qaloon.10.ttf`)

Plus exact 15-line word-to-line geometry from Quran.com v4 API (604 pages)
and a 6-bit pairwise diff bitmask enabling instant live comparison between
ANY 2 of the 4 Riwayat (same Imam OR cross-Imam):
  Bit 0 (1):  Hafs    <-> Shu'bah
  Bit 1 (2):  Warsh   <-> Qalun
  Bit 2 (4):  Hafs    <-> Warsh
  Bit 3 (8):  Hafs    <-> Qalun
  Bit 4 (16): Shu'bah <-> Warsh
  Bit 5 (32): Shu'bah <-> Qalun
"""

import concurrent.futures
import difflib
import json
import os
import re
import sqlite3
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS_QURAN_DIR = ROOT / "assets" / "database" / "quran"
ASSETS_FONTS_DIR = ROOT / "assets" / "fonts"
CACHE_DIR = Path(os.environ.get("MUSHAF_CACHE_DIR", str(ROOT / "build" / "mushaf_cache")))

HAFS_JSON_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/data/hafsData_v18.json"
SHOUBA_JSON_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/shouba/data/ShoubaData08.json"
WARSH_JSON_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/warsh/data/warshData_v10.json"
QALOON_JSON_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/qaloon/data/QaloonData_v10.json"

HAFS_FONT_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/font/hafs.18.ttf"
SHOUBA_FONT_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/shouba/font/shouba.8.ttf"
WARSH_FONT_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/warsh/font/warsh.10.ttf"
QALOON_FONT_URL = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/qaloon/font/qaloon.10.ttf"

QURAN_COM_PAGE_URL = (
    "https://api.quran.com/api/v4/verses/by_page/{page}"
    "?mushaf=2&words=true&word_fields=line_number,page_number,text_uthmani&per_page=50"
)

HEADERS = {"User-Agent": "ZadAlMumin-MushafBuilder/2.1"}

# 6-bit pairwise diff flags (MUST match RiwayahCatalog.diffBitFor in Dart)
DIFF_HAFS_SHUBAH = 1
DIFF_WARSH_QALUN = 2
DIFF_HAFS_WARSH = 4
DIFF_HAFS_QALUN = 8
DIFF_SHUBAH_WARSH = 16
DIFF_SHUBAH_QALUN = 32

# Arabic diacritics & Quranic marks regex for stripping harakat when aligning
DIACRITICS_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08F0-\u08F2]")
# Waqf & decorative marks stripped ONLY when computing semantic diff equality
WAQF_ONLY_RE = re.compile(r"[\u06D6-\u06DB\u06DF\u06E0\u06E2\u06E3\u06ED\u06DE\u06E9\u0640]")
# Imalah / Ishmam / Tasheel / special Qira'at marks in KFGQPC fonts
QIRAAT_MARKS = {"\u06EA", "\u06EB", "\u06EC", "\u06E9", "\u065C", "\u0653", "\u0654", "\u0655", "\u06EA", "\u06EB", "\u06EC"}
ARABIC_DIGITS_RE = re.compile(r"^[\u0660-\u0669\u06F0-\u06F9\u00A0\s\u06DE]+$")

# Official KFGQPC v10 Basmalah (for Hafs Al-Fatihah ayah 1 slots 0..3)
V10_BASMALAH_WORDS = ["بِسْمِ", "اِ۬للهِ", "اَ۬لرَّحْمَٰنِ", "اِ۬لرَّحِيمِ"]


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
    s = (
        text.replace("ٱ", "ا")
        .replace("أ", "ا")
        .replace("إ", "ا")
        .replace("آ", "ا")
        .replace("ے", "ي")
        .replace("ى", "ي")
        .replace("ة", "ه")
        .replace("ؤ", "و")
        .replace("ئ", "ي")
    )
    return DIACRITICS_RE.sub("", s)


def align_skeleton(text: str) -> str:
    """Extra-lenient consonant skeleton for aligning Warsh/Qalun onto Hafs."""
    return strip_diacritics(text).replace("ء", "")


def norm_cross_edition(w: str) -> str:
    """
    Normalizes purely typographic encoding differences between KFGQPC v18/v8
    and KFGQPC v10 while strictly preserving genuine Qira'at recitation diffs
    (بدل، نقل، تقليل، إمالة، صلة ميم الجمع، إبدال، همزتين، تغليظ، فرش).
    """
    if not w:
        return ""
    s = WAQF_ONLY_RE.sub("", w)
    # Initial/prefixed v10 Hamzat al-Wasl (ا + vowel + ۬/۪) -> ٱ
    s = re.sub(r"^ا[\u064E\u064F\u0650]?[\u06EC\u06EA\u06E0]", "ٱ", s)
    s = re.sub(r"([وفبكل])ا[\u064E\u064F\u0650]?[\u06EC\u06EA\u06E0]", r"\1ٱ", s)
    # Also normalize prefixed bare ا before ل (بِالْ vs بِٱلْ)
    s = re.sub(r"([وفبكل][\u064E\u064F\u0650]?)ا(ل[\u0652\u06E1\u0651]?)", r"\1ٱ\2", s)
    s = re.sub(r"^ا(ل[\u0652\u06E1\u0651]?)", r"ٱ\1", s)
    # Normalize ٱ to ا uniformly for cross-edition equality
    s = s.replace("ٱ", "ا")
    # Unify sukun variants (ۡ vs ْ)
    s = s.replace("\u06E1", "\u0652")
    # Unify dotless final ya (ے -> ي)
    s = s.replace("\u06D2", "\u064A")
    # Unify tanween spacing variants (U+08F0-08F2 -> U+064B-064D)
    s = s.replace("\u08F0", "\u064B").replace("\u08F1", "\u064C").replace("\u08F2", "\u064D")
    # Unify tanween fatha order (اٗ / ًا / ٗا / ًى / ىً)
    s = s.replace("ا\u0657", "اً").replace("\u0657ا", "اً").replace("\u0657", "\u064B")
    s = s.replace("اً", "ًا").replace("ىً", "ًى")
    # Unify silent alef on plural waw (وْا vs وا)
    s = s.replace("وْا", "وا").replace("واْ", "وا")
    # Unify dagger alef order with fatha / ya maqsura
    s = s.replace("\u064E\u0670", "\u0670").replace("ىٰ", "ى").replace("ٰى", "ى")
    # Unify Allah & common spelling shaddas omitted in v10
    s = (
        s.replace("لِلهِ", "لِلَّهِ")
        .replace("لِله", "لِلَّه")
        .replace("اللهِ", "اللَّهِ")
        .replace("اللهَ", "اللَّهَ")
        .replace("اللهُ", "اللَّهُ")
        .replace("الذِ", "الَّذِ")
        .replace("التِ", "الَّتِ")
        .replace("الذَ", "الَّذَ")
    )
    # Unify assimilated noon/meem sukun omitted in v18 vs written in v10
    s = s.replace("نْ", "ن").replace("مْ", "م")
    # Unify initial assimilated shadda after nun/tanween (e.g. يَّقُولُ vs يَقُولُ)
    if len(s) >= 2 and s[0] in ("ي", "و", "ن", "م", "ر", "ل") and s[1] == "\u0651":
        s = s[0] + s[2:]
    # Strip trailing pure fatha/kasra/damma? NO - preserve genuine vowel diffs like يَخْدَعُونَ vs يُخٰدِعُونَ!
    # Unify non-semantic word-final bare sukun on consonants (except meem-silah which uses ۥ)
    s = re.sub(r"([\u0621-\u064A])\u0652$", r"\1", s)
    # Normalize trailing fatha on pure preposition/demonstrative? Keep strictly accurate.
    # Normalize initial hamza + alef+fatha on muqatta'at
    s = s.replace("لَّهِ", "لَّهِ")
    return s


def norm_warsh_qalun(w: str) -> str:
    """Within KFGQPC v10, strip ONLY pure waqf signs so every Warsh vs Qalun diff is exact."""
    if not w:
        return ""
    return WAQF_ONLY_RE.sub("", w)


def split_kfgqpc_words(aya_text: str) -> tuple[list[str], str]:
    """
    KFGQPC aya_text ends with a non-breaking space (\u00A0) followed by the Arabic-Indic ayah number glyph.
    Also strips standalone hizb quarter markers '۞' so word slots align cleanly.
    """
    cleaned = aya_text.strip()
    parts = [p for p in re.split(r"[\s\u00A0]+", cleaned) if p and p != "۞"]
    if parts and ARABIC_DIGITS_RE.match(parts[-1]):
        return parts[:-1], parts[-1]
    return parts, ""


def classify_diff(word_a: str, word_b: str) -> str:
    if any(ch in word_b for ch in QIRAAT_MARKS) and not any(ch in word_a for ch in QIRAAT_MARKS):
        return "imalah_mark"
    if any(ch in word_a for ch in QIRAAT_MARKS) and not any(ch in word_b for ch in QIRAAT_MARKS):
        return "imalah_mark"
    if strip_diacritics(word_a) == strip_diacritics(word_b):
        return "harakat"
    return "letters"


def generate_shubah_note(hafs_word: str, shubah_word: str, diff_cat: str) -> str:
    """Concise Arabic pronunciation explanation comparing Shu'bah vs Hafs."""
    h_plain = strip_diacritics(hafs_word)
    s_plain = strip_diacritics(shubah_word)

    if "\u06EA" in shubah_word and "\u06EA" not in hafs_word:
        return f"يُميل شعبة الألف إمالةً كبرى نحو الياء ({shubah_word})، ويقرؤها حفص بالفتح ({hafs_word})."
    if "\u06EA" in hafs_word and "\u06EA" not in shubah_word:
        return f"يُميل حفص الألف ({hafs_word})، ويقرؤها شعبة بالفتح ({shubah_word})."
    if "\u06DC" in hafs_word and "\u06DC" not in shubah_word:
        return f"يسكت حفص سكتةً لطيفةً بلا تنفس ({hafs_word})، ويصلها شعبة من غير سكت ({shubah_word})."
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
    if h_plain == s_plain and h_plain.endswith("ي"):
        if shubah_word.endswith("يَ") and not hafs_word.endswith("يَ"):
            return f"يقرأ شعبة بفتح ياء الإضافة وصلاً ({shubah_word})، ويقرؤها حفص بالإسكان ({hafs_word})."
        if hafs_word.endswith("يَ") and not shubah_word.endswith("يَ"):
            return f"يقرأ شعبة بإسكان ياء الإضافة ({shubah_word})، ويقرؤها حفص بالفتح وصلاً ({hafs_word})."
    if len(h_plain) == len(s_plain) and len(h_plain) >= 3:
        if h_plain[0] == "ت" and s_plain[0] == "ي" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بياء الغيب ({shubah_word})، ويقرأ حفص بتاء الخطاب ({hafs_word})."
        if h_plain[0] == "ي" and s_plain[0] == "ت" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بتاء الخطاب ({shubah_word})، ويقرأ حفص بياء الغيب ({hafs_word})."
        if h_plain[0] == "ي" and s_plain[0] == "ن" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بنون العظمة ({shubah_word})، ويقرأ حفص بياء الغيب ({hafs_word})."
        if h_plain[0] == "ن" and s_plain[0] == "ي" and h_plain[1:] == s_plain[1:]:
            return f"يقرأ شعبة بياء الغيب ({shubah_word})، ويقرأ حفص بنون العظمة ({hafs_word})."
    if h_plain == s_plain:
        if shubah_word.count("\u0651") > hafs_word.count("\u0651"):
            return f"يقرأ شعبة بالتشديد ({shubah_word})، ويقرأ حفص بالتخفيف ({hafs_word})."
        if hafs_word.count("\u0651") > shubah_word.count("\u0651"):
            return f"يقرأ شعبة بالتخفيف ({shubah_word})، ويقرأ حفص بالتشديد ({hafs_word})."
        return f"يقرأ شعبة ({shubah_word}) ويقرأ حفص ({hafs_word}) باختلاف في ضبط الحركات."
    if diff_cat == "imalah_mark":
        return f"يقرأ شعبة ({shubah_word}) بضبط الهمز أو العلامة، ويقرأ حفص ({hafs_word})."
    return f"يقرأ شعبة ({shubah_word}) بدل قراءة حفص ({hafs_word})."


def generate_warsh_qalun_note(warsh_word: str, qalun_word: str) -> str:
    """Concise Arabic pronunciation explanation comparing Warsh vs Qalun ('an Nafi')."""
    if not warsh_word or not qalun_word:
        return f"اختلاف رسم وتقسيم كلمات بين ورش ({warsh_word}) وقالون ({qalun_word})."
    # Silat meem al-jam' (ۥٓ vs ْ)
    if "مُ\u06E5" in warsh_word and "مُ\u06E5" not in qalun_word:
        return f"يَصِلُ ورش ميم الجمع بواو مدّية عند همزة القطع ({warsh_word})، ولِقالون الإسكان أو الصلة ({qalun_word})."
    if "مُ\u06E5" in qalun_word and "مُ\u06E5" not in warsh_word:
        return f"يقرأ قالون بصلة ميم الجمع ({qalun_word})، ويقرأ ورش ({warsh_word})."
    # Taqleel / Imalah dot (۪ U+06EA)
    if "\u06EA" in warsh_word and "\u06EA" not in qalun_word:
        return f"يُقلّل ورش الألف بين الفتح والإمالة ({warsh_word})، ويقرؤها قالون بالفتح ({qalun_word})."
    if "\u06EA" in qalun_word and "\u06EA" not in warsh_word:
        return f"يُميل قالون هذه الكلمة ({qalun_word})، ويقرؤها ورش ({warsh_word})."
    # Naql (transfer of hamza vowel to preceding consonant: اِ۬لَاخِرِ vs اِ۬لْأٓخِرِ)
    if "لَ" in warsh_word and "لْأ" in qalun_word:
        return f"ينقل ورش حركة الهمزة إلى الساكن قبلها مع حذف الهمزة ({warsh_word})، ويحقّق قالون الهمز ({qalun_word})."
    if "اِ۬لَا" in warsh_word and "اِ۬لْأ" in qalun_word:
        return f"ينقل ورش حركة الهمزة إلى اللام الساكنة ({warsh_word})، ويحقّقها قالون ({qalun_word})."
    # Ibdal of hamza sakinah (يُومِنُونَ vs يُؤْمِنُونَ)
    if "ؤْ" in qalun_word and "ؤْ" not in warsh_word:
        return f"يُبدل ورش الهمزة الساكنة حرفَ مدّ من جنس حركة ما قبلها ({warsh_word})، ويحقّقها قالون ({qalun_word})."
    if "ئْ" in qalun_word and "ئْ" not in warsh_word:
        return f"يُبدل ورش الهمزة الساكنة ياءً مدّية ({warsh_word})، ويحقّقها قالون ({qalun_word})."
    # Madd al-Badal (اٰمَنُوا vs ءَامَنُوا)
    if "اٰ" in warsh_word and "ءَا" in qalun_word:
        return f"يمدّ ورش مدّ البدل (قصر/توسط/إشباع) ({warsh_word})، ولِقالون القصر فقط ({qalun_word})."
    # Madd Munfasil (\u0653)
    if "\u0653" in warsh_word and "\u0653" not in qalun_word:
        return f"يُشبع ورش المدّ المنفصل أو المتصل ({warsh_word})، ولِقالون القصر أو التوسط ({qalun_word})."
    if "\u0653" in qalun_word and "\u0653" not in warsh_word:
        return f"يقرأ قالون بزيادة المدّ ({qalun_word})، ويقرأ ورش ({warsh_word})."
    # Ya al-idafah / ghayb / khitab / general farsh
    w_plain = strip_diacritics(warsh_word)
    q_plain = strip_diacritics(qalun_word)
    if w_plain == q_plain:
        return f"يقرأ ورش ({warsh_word}) ويقرأ قالون ({qalun_word}) باختلاف في الضبط أو المدّ أو الهمز."
    return f"يقرأ ورش ({warsh_word}) بدل قراءة قالون ({qalun_word})."


def align_words_to_hafs(hafs_words: list[str], other_words: list[str], lenient: bool = False) -> list[str]:
    """
    Aligns any Riwayah's word list onto Hafs word slots so every Hafs slot
    maps deterministically to its exact counterpart word(s).
    """
    if len(hafs_words) == len(other_words):
        return list(other_words)

    fn = align_skeleton if lenient else strip_diacritics
    h_norm = [fn(w) for w in hafs_words]
    o_norm = [fn(w) for w in other_words]
    matcher = difflib.SequenceMatcher(None, h_norm, o_norm, autojunk=False)
    aligned = list(hafs_words)

    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        if tag == "equal":
            for offset in range(i2 - i1):
                aligned[i1 + offset] = other_words[j1 + offset]
        elif tag == "replace":
            h_len = i2 - i1
            o_len = j2 - j1
            if h_len == o_len:
                for offset in range(h_len):
                    aligned[i1 + offset] = other_words[j1 + offset]
            elif h_len > 0 and o_len > 0:
                aligned[i1] = " ".join(other_words[j1:j2])
                for idx in range(i1 + 1, i2):
                    aligned[idx] = ""
        elif tag == "delete":
            for idx in range(i1, i2):
                aligned[idx] = ""
        elif tag == "insert":
            target = min(i1, len(aligned) - 1)
            aligned[target] = (aligned[target] + " " + " ".join(other_words[j1:j2])).strip()

    return aligned


def group_words_by_surah(rows: list[dict], surah_key: str) -> dict[int, list[str]]:
    by_surah: dict[int, list[str]] = {}
    for r in rows:
        sn = int(r[surah_key])
        w_list, _ = split_kfgqpc_words(r["aya_text"])
        by_surah.setdefault(sn, []).extend(w_list)
    return by_surah


def map_words_to_page_lines(
    kfgqpc_words: list[str],
    ayah_end_marker: str,
    qcom_words: list[dict],
    fallback_page: int,
    fallback_line_start: int,
    fallback_line_end: int,
) -> list[tuple[int, int, str, bool]]:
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

    print("[1/6] Ensuring KFGQPC fonts (Hafs v18, Shu'bah v8, Warsh v10, Qalun v10)...")
    download_file(HAFS_FONT_URL, ASSETS_FONTS_DIR / "kfgqpc_hafs_v18.ttf")
    download_file(SHOUBA_FONT_URL, ASSETS_FONTS_DIR / "kfgqpc_shouba_v8.ttf")
    download_file(WARSH_FONT_URL, ASSETS_FONTS_DIR / "kfgqpc_warsh_v10.ttf")
    download_file(QALOON_FONT_URL, ASSETS_FONTS_DIR / "kfgqpc_qaloon_v10.ttf")

    print("[2/6] Loading KFGQPC datasets (Hafs, Shu'bah, Warsh, Qalun)...")
    hafs_data = json.loads(download_file(HAFS_JSON_URL, CACHE_DIR / "hafsData_v18.json").read_text(encoding="utf-8"))
    shouba_data = json.loads(download_file(SHOUBA_JSON_URL, CACHE_DIR / "ShoubaData08.json").read_text(encoding="utf-8"))
    warsh_data = json.loads(download_file(WARSH_JSON_URL, CACHE_DIR / "warshData_v10.json").read_text(encoding="utf-8"))
    qaloon_data = json.loads(download_file(QALOON_JSON_URL, CACHE_DIR / "QaloonData_v10.json").read_text(encoding="utf-8"))

    assert len(hafs_data) == 6236 and len(shouba_data) == 6236
    assert len(warsh_data) == 6214 and len(qaloon_data) == 6214

    print("[3/6] Aligning Warsh & Qalun surah-by-surah onto Hafs word indices...")
    hafs_by_surah = group_words_by_surah(hafs_data, "sora")
    warsh_by_surah = group_words_by_surah(warsh_data, "sura_no")
    qaloon_by_surah = group_words_by_surah(qaloon_data, "sura_no")

    aligned_warsh_by_surah: dict[int, list[str]] = {}
    aligned_qaloon_by_surah: dict[int, list[str]] = {}
    for sn in range(1, 115):
        h_s = hafs_by_surah[sn]
        if sn == 1:
            # Hafs Al-Fatihah includes Basmalah as slots 0..3; align Warsh/Qalun onto [4:]
            w_tail = align_words_to_hafs(h_s[4:], warsh_by_surah[sn], lenient=True)
            q_tail = align_words_to_hafs(h_s[4:], qaloon_by_surah[sn], lenient=True)
            aligned_warsh_by_surah[sn] = V10_BASMALAH_WORDS + w_tail
            aligned_qaloon_by_surah[sn] = V10_BASMALAH_WORDS + q_tail
        else:
            aligned_warsh_by_surah[sn] = align_words_to_hafs(h_s, warsh_by_surah[sn], lenient=True)
            aligned_qaloon_by_surah[sn] = align_words_to_hafs(h_s, qaloon_by_surah[sn], lenient=True)
        assert len(aligned_warsh_by_surah[sn]) == len(h_s), f"Warsh length mismatch in surah {sn}"
        assert len(aligned_qaloon_by_surah[sn]) == len(h_s), f"Qalun length mismatch in surah {sn}"

    print("[4/6] Loading 15-line Madinah Mushaf layout for all 604 pages...")
    pages_qcom: dict[int, dict] = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as pool:
        future_map = {pool.submit(fetch_page_layout, p): p for p in range(1, 605)}
        done = 0
        for fut in concurrent.futures.as_completed(future_map):
            p = future_map[fut]
            pages_qcom[p] = fut.result()
            done += 1
            if done % 200 == 0 or done == 604:
                print(f"      Loaded {done}/604 pages...")

    qcom_by_verse: dict[tuple[int, int], tuple[int, list[dict]]] = {}
    for p in range(1, 605):
        for v in pages_qcom[p].get("verses", []):
            surah_s, ayah_s = v["verse_key"].split(":")
            key = (int(surah_s), int(ayah_s))
            stamped_words = []
            for w in v.get("words", []):
                w_copy = dict(w)
                w_copy["page_number"] = p
                stamped_words.append(w_copy)
            if key in qcom_by_verse:
                qcom_by_verse[key][1].extend(stamped_words)
            else:
                qcom_by_verse[key] = (p, stamped_words)

    print("[5/6] Building 4-Riwayah SQLite schema with 6-bit pairwise diff_mask...")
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
            line_type TEXT NOT NULL,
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
            shubah_text TEXT,
            warsh_text TEXT,
            qalun_text TEXT,
            diff_mask INTEGER NOT NULL DEFAULT 0,
            diff_category TEXT,
            pronunciation_note TEXT,
            warsh_qalun_note TEXT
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
        CREATE INDEX idx_words_diff_mask ON mushaf_words(diff_mask);
        CREATE INDEX idx_diffs_page ON ayah_diffs(page);
    """)

    cur.executemany(
        "INSERT INTO metadata(key, value) VALUES (?, ?)",
        [
            ("schema_version", "3"),
            ("total_pages", "604"),
            ("lines_per_page", "15"),
            ("primary_riwayah", "hafs_asim"),
            ("supported_riwayat", "hafs_asim,shubah_asim,warsh_nafi,qalun_nafi"),
            ("source", "KFGQPC Hafs v18 + Shu'bah v8 + Warsh v10 + Qalun v10 + Madinah 15-line"),
        ],
    )

    surah_meta: dict[int, list] = {}
    page_lines: dict[int, dict[int, tuple[str, int, int]]] = {p: {} for p in range(1, 605)}
    line_word_buckets: dict[tuple[int, int], list[tuple]] = {}
    surah_word_cursor: dict[int, int] = {sn: 0 for sn in range(1, 115)}

    pair_counts = {
        "hafs_shubah": 0,
        "warsh_qalun": 0,
        "hafs_warsh": 0,
        "hafs_qalun": 0,
        "shubah_warsh": 0,
        "shubah_qalun": 0,
    }
    total_ayah_diffs = 0
    total_non_end_words = 0

    for h, s in zip(hafs_data, shouba_data):
        surah_no = int(h["sora"])
        ayah_no = int(h["aya_no"])
        fallback_page = int(h["page"])
        juz = int(h["jozz"])
        line_start = int(h["line_start"])
        line_end = int(h["line_end"])

        h_words, h_end = split_kfgqpc_words(h["aya_text"])
        s_words, _ = split_kfgqpc_words(s["aya_text"])
        aligned_s = align_words_to_hafs(h_words, s_words, lenient=False)

        cursor = surah_word_cursor[surah_no]
        w_slice = aligned_warsh_by_surah[surah_no][cursor : cursor + len(h_words)]
        q_slice = aligned_qaloon_by_surah[surah_no][cursor : cursor + len(h_words)]
        surah_word_cursor[surah_no] = cursor + len(h_words)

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

        if ayah_no == 1:
            first_ayah_page = mapped_tokens[0][0] if mapped_tokens else ayah_start_page
            first_ayah_line = mapped_tokens[0][1] if mapped_tokens else line_start
            if surah_no == 1:
                if first_ayah_line > 1:
                    page_lines[first_ayah_page][first_ayah_line - 1] = ("surah_header", surah_no, 1)
            elif surah_no == 9:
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
        for tok_page, line_no, h_tok, is_end in mapped_tokens:
            is_centered = 1 if tok_page in (1, 2) else 0
            page_lines[tok_page].setdefault(line_no, ("ayah", surah_no, is_centered))

            shubah_col = None
            warsh_col = None
            qalun_col = None
            diff_mask = 0
            diff_cat = None
            shubah_note = None
            wq_note = None

            if not is_end:
                total_non_end_words += 1
                s_tok = aligned_s[word_idx] if word_idx < len(aligned_s) else h_tok
                w_tok = w_slice[word_idx] if word_idx < len(w_slice) else h_tok
                q_tok = q_slice[word_idx] if word_idx < len(q_slice) else w_tok

                warsh_col = w_tok
                if q_tok != w_tok:
                    qalun_col = q_tok

                if s_tok != h_tok:
                    shubah_col = s_tok
                    diff_cat = classify_diff(h_tok, s_tok)
                    shubah_note = generate_shubah_note(h_tok, s_tok, diff_cat)
                    diff_mask |= DIFF_HAFS_SHUBAH
                    pair_counts["hafs_shubah"] += 1
                    ayah_diff_count += 1

                if norm_warsh_qalun(w_tok) != norm_warsh_qalun(q_tok):
                    diff_mask |= DIFF_WARSH_QALUN
                    pair_counts["warsh_qalun"] += 1
                    wq_note = generate_warsh_qalun_note(w_tok, q_tok)
                    if diff_cat is None:
                        diff_cat = classify_diff(w_tok, q_tok)

                nh = norm_cross_edition(h_tok)
                ns = norm_cross_edition(s_tok)
                nw = norm_cross_edition(w_tok)
                nq = norm_cross_edition(q_tok)

                if nh != nw:
                    diff_mask |= DIFF_HAFS_WARSH
                    pair_counts["hafs_warsh"] += 1
                if nh != nq:
                    diff_mask |= DIFF_HAFS_QALUN
                    pair_counts["hafs_qalun"] += 1
                if ns != nw:
                    diff_mask |= DIFF_SHUBAH_WARSH
                    pair_counts["shubah_warsh"] += 1
                if ns != nq:
                    diff_mask |= DIFF_SHUBAH_QALUN
                    pair_counts["shubah_qalun"] += 1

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
                h_tok,
                shubah_col,
                warsh_col,
                qalun_col,
                diff_mask,
                diff_cat,
                shubah_note,
                wq_note,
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

    cur.executemany(
        "INSERT INTO surahs(surah_number, name_ar, name_en, start_page, ayah_count) VALUES (?, ?, ?, ?, ?)",
        [(sn, v[0], v[1], v[2], v[3]) for sn, v in sorted(surah_meta.items())],
    )

    line_rows = []
    for p in range(1, 605):
        for ln, (ltype, sn, centered) in sorted(page_lines[p].items()):
            line_rows.append((p, ln, ltype, sn, centered))
    cur.executemany(
        "INSERT OR REPLACE INTO mushaf_lines(page, line_number, line_type, surah_number, is_centered) VALUES (?, ?, ?, ?, ?)",
        line_rows,
    )

    word_rows = []
    for key in sorted(line_word_buckets.keys()):
        word_rows.extend(line_word_buckets[key])
    cur.executemany(
        """
        INSERT INTO mushaf_words(
            page, line_number, position_in_line, surah_number, ayah_number,
            word_index_in_ayah, is_ayah_end, hafs_text, shubah_text,
            warsh_text, qalun_text, diff_mask, diff_category,
            pronunciation_note, warsh_qalun_note
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        word_rows,
    )

    conn.commit()

    print("[6/6] Running strict integrity checks...")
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

    # Quick sanity check on Al-Fatihah Hafs <-> Warsh diffs
    fatihah_hw = cur.execute(
        """
        SELECT ayah_number, hafs_text, warsh_text
        FROM mushaf_words
        WHERE surah_number = 1 AND is_ayah_end = 0 AND (diff_mask & ?) != 0
        """,
        (DIFF_HAFS_WARSH,),
    ).fetchall()
    print(f"      Al-Fatihah Hafs<->Warsh diffs ({len(fatihah_hw)}): {fatihah_hw}")

    cur.execute("VACUUM")
    conn.close()

    size_mb = db_path.stat().st_size / (1024 * 1024)
    print(f"DONE! Created {db_path} ({size_mb:.2f} MB)")
    print(f"      Total lines: {len(line_rows)}, Non-end words: {total_non_end_words}, Total tokens: {len(word_rows)}")
    print(f"      Pairwise word diffs across entire Quran:")
    for k, v in pair_counts.items():
        pct = 100.0 * v / max(1, total_non_end_words)
        print(f"        - {k:14s}: {v:6d} ({pct:5.2f}%)")
    print(f"      Hafs/Shu'bah ayah diffs: {total_ayah_diffs}")


if __name__ == "__main__":
    build_database()
