#!/usr/bin/env python3
"""
Generates assets/database/quran/kufi_to_madani_ayah_map.json so Warsh & Qalun
audio timings (numbered in Madani Akhir: 6,214 ayahs) map EXACTLY onto the
app's Kufi Mushaf ayah numbering (6,236 ayahs) across all 114 surahs.

Each non-identity surah maps surah_number -> list of [mStart, mEnd, startFrac]
indexed by (kufi_ayah - 1):
  - mStart == 0: Al-Fatihah Basmalah (0ms -> madani[1].startMs)
  - mStart > 0:  Madani Akhir ayah number (1-based)
  - startFrac:   0.0 at start of mStart, or proportional fraction inside mStart
                 when multiple consecutive Kufi ayahs share one Madani ayah
                 (e.g. Al-Baqarah Kufi 1 "الم" + Kufi 2 "ذلك الكتاب" inside Madani 1).
"""

import difflib
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE_DIR = ROOT / "build" / "mushaf_cache"
OUT_PATH = ROOT / "assets" / "database" / "quran" / "kufi_to_madani_ayah_map.json"

AR_DIG = re.compile(r"^[\u0660-\u0669\u06F0-\u06F9\u00A0\s\u06DE]+$")
DIAC = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08F0-\u08F2]")


def skel(w: str) -> str:
    s = (
        w.replace("ٱ", "ا")
        .replace("أ", "ا")
        .replace("إ", "ا")
        .replace("آ", "ا")
        .replace("ى", "ي")
        .replace("ے", "ي")
        .replace("ة", "ه")
        .replace("ؤ", "و")
        .replace("ئ", "ي")
        .replace("ء", "")
    )
    return DIAC.sub("", s)


def split_words(text: str) -> list[str]:
    parts = [p for p in re.split(r"[\s\u00A0]+", text.strip()) if p and p != "۞"]
    if parts and AR_DIG.match(parts[-1]):
        parts = parts[:-1]
    return parts


def token_weight(word: str) -> float:
    """Estimates spoken duration weight (giving prolonged Muqatta'at realistic weight)."""
    plain = skel(word)
    # Disjointed letters (الم، المص، كهيعص، حم، طس، يس، طسم...) carry madd lazim 6 counts per letter
    if "\u0653" in word and len(plain) <= 6 and plain.startswith(("ال", "حم", "كه", "طس", "يس", "عس", "ق", "ن", "ص")):
        return max(4.0, len(plain) * 2.8)
    return max(1.0, len(plain) * 1.0)


def main() -> None:
    hafs = json.loads((CACHE_DIR / "hafsData_v18.json").read_text(encoding="utf-8"))
    warsh = json.loads((CACHE_DIR / "warshData_v10.json").read_text(encoding="utf-8"))

    hafs_by_s: dict[int, list[tuple[int, list[str]]]] = {}
    for r in hafs:
        sn = int(r["sora"])
        hafs_by_s.setdefault(sn, []).append((int(r["aya_no"]), split_words(r["aya_text"])))

    warsh_by_s: dict[int, list[tuple[int, list[str]]]] = {}
    for r in warsh:
        sn = int(r["sura_no"])
        warsh_by_s.setdefault(sn, []).append((int(r["aya_no"]), split_words(r["aya_text"])))

    compact_map: dict[str, list[list]] = {}

    for sn in range(1, 115):
        h_ayahs = sorted(hafs_by_s[sn], key=lambda x: x[0])
        w_ayahs = sorted(warsh_by_s[sn], key=lambda x: x[0])

        # Flatten with ayah labels
        h_tokens: list[tuple[int, str]] = []
        for a_no, ws in h_ayahs:
            for w in ws:
                h_tokens.append((a_no, w))

        w_tokens: list[tuple[int, str]] = []
        for a_no, ws in w_ayahs:
            for w in ws:
                w_tokens.append((a_no, w))

        # Build mapping for Surah 1 with explicit Basmalah = Madani 0
        if sn == 1:
            h_tail = h_tokens[4:]  # after 4 Basmalah words
            w_all = w_tokens
            mapped_madani: list[int] = [0, 0, 0, 0]
            h_skel = [skel(t[1]) for t in h_tail]
            w_skel = [skel(t[1]) for t in w_all]
            sm = difflib.SequenceMatcher(None, h_skel, w_skel, autojunk=False)
            tail_map = [w_all[0][0]] * len(h_tail)
            for tag, i1, i2, j1, j2 in sm.get_opcodes():
                if tag == "equal":
                    for off in range(i2 - i1):
                        tail_map[i1 + off] = w_all[j1 + off][0]
                elif tag == "replace":
                    hl, wl = i2 - i1, j2 - j1
                    for off in range(hl):
                        wj = j1 + min(int(off * wl / max(1, hl)), max(0, wl - 1))
                        tail_map[i1 + off] = w_all[wj][0]
                elif tag == "delete":
                    ref = w_all[min(j1, len(w_all) - 1)][0]
                    for off in range(i2 - i1):
                        tail_map[i1 + off] = ref
            mapped_madani.extend(tail_map)
        else:
            h_skel = [skel(t[1]) for t in h_tokens]
            w_skel = [skel(t[1]) for t in w_tokens]
            sm = difflib.SequenceMatcher(None, h_skel, w_skel, autojunk=False)
            mapped_madani = [w_tokens[0][0]] * len(h_tokens)
            for tag, i1, i2, j1, j2 in sm.get_opcodes():
                if tag == "equal":
                    for off in range(i2 - i1):
                        mapped_madani[i1 + off] = w_tokens[j1 + off][0]
                elif tag == "replace":
                    hl, wl = i2 - i1, j2 - j1
                    for off in range(hl):
                        wj = j1 + min(int(off * wl / max(1, hl)), max(0, wl - 1))
                        mapped_madani[i1 + off] = w_tokens[wj][0]
                elif tag == "delete":
                    ref = w_tokens[min(j1, len(w_tokens) - 1)][0]
                    for off in range(i2 - i1):
                        mapped_madani[i1 + off] = ref

        # Aggregate word-level mapping -> per-Kufi-ayah [mStart, mEnd, weight]
        by_kufi: dict[int, list[tuple[int, float]]] = {}
        for (k_no, word), m_no in zip(h_tokens, mapped_madani):
            by_kufi.setdefault(k_no, []).append((m_no, token_weight(word)))

        # Total duration weight inside each Madani ayah (for proportional sub-splits)
        madani_total_weight: dict[int, float] = {}
        for k_no in range(1, len(h_ayahs) + 1):
            for m_no, wt in by_kufi[k_no]:
                madani_total_weight[m_no] = madani_total_weight.get(m_no, 0.0) + wt

        madani_consumed_weight: dict[int, float] = {}
        entries: list[list] = []
        is_identity = True

        for k_no in range(1, len(h_ayahs) + 1):
            pairs = by_kufi[k_no]
            m_list = [p[0] for p in pairs]
            m_start = min(m_list)
            m_end = max(m_list)

            tot_w = madani_total_weight.get(m_start, 1.0)
            prev_w = madani_consumed_weight.get(m_start, 0.0)
            frac = round(min(0.92, prev_w / tot_w), 3) if prev_w > 0 else 0.0

            for m_no, wt in pairs:
                madani_consumed_weight[m_no] = madani_consumed_weight.get(m_no, 0.0) + wt

            if m_start != k_no or m_end != k_no or frac > 0.0:
                is_identity = False
            entries.append([m_start, m_end, frac])

        if not is_identity:
            compact_map[str(sn)] = entries

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(compact_map, separators=(",", ":")), encoding="utf-8")

    print(f"Wrote {OUT_PATH} ({OUT_PATH.stat().st_size} bytes)")
    print(f"Non-identity surahs: {len(compact_map)}/114")
    for check in ["1", "2", "19", "93"]:
        if check in compact_map:
            e = compact_map[check]
            print(f"  Surah {check}: len={len(e)}, first5={e[:5]}, last={e[-1]}")
        else:
            print(f"  Surah {check}: IDENTITY (1:1)")


if __name__ == "__main__":
    main()
