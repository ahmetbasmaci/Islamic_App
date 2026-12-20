"""Resumable GPU-accelerated Forced Alignment pipeline for Quran Surah MP3s.

Downloads each surah MP3, extracts word-level timestamps with faster-whisper
(NVIDIA CUDA GPU with automatic CPU int8 fallback), aligns them monotonically
against the exact Quran text in assets/database/quran/allQuran.json, and saves
compact millisecond ayah timings after every surah (100% resumable).

Output JSON schema (compact, ~150 KB for all 6,236 ayahs):
{
  "reciter": "yasser_salama_hadr",
  "base_url": "https://media.way2quran.com/yasser-salama/hafs-an-asim/hadr/",
  "model": "small",
  "surahs": {
    "1": [[1, 0, 4120], [2, 4120, 8450], ...],
    ...
  }
}

Usage:
  python scripts/audio/align_quran_timings.py --surahs 1,36        # Quick pilot test
  python scripts/audio/align_quran_timings.py                      # Full 114 surahs (resumable)
"""
import argparse
import difflib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.request
from typing import Dict, List, Optional, Tuple

import numpy as np


def _register_windows_cuda_dlls() -> None:
    """Expose pip-installed nvidia-cublas-cu12 & nvidia-cudnn-cu12 DLLs on Windows."""
    if os.name != 'nt':
        return
    import site
    roots = list(site.getsitepackages()) + [site.getusersitepackages()]
    added = []
    for root in roots:
        for sub in ('nvidia\\cublas\\bin', 'nvidia\\cudnn\\bin', 'nvidia\\cuda_runtime\\bin'):
            p = os.path.join(root, sub)
            if os.path.isdir(p) and p not in added:
                try:
                    os.add_dll_directory(p)
                except Exception:
                    pass
                added.append(p)
    if added:
        os.environ['PATH'] = os.pathsep.join(added) + os.pathsep + os.environ.get('PATH', '')


_register_windows_cuda_dlls()

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
DEFAULT_QURAN_JSON = os.path.join(ROOT, 'assets', 'database', 'quran', 'allQuran.json')
DEFAULT_BASE_URL = 'https://media.way2quran.com/yasser-salama/hafs-an-asim/hadr/'
DEFAULT_OUTPUT = os.path.join(ROOT, 'docs', 'audio_timings', 'yasser_salama_hadr_timings.json')

# Strip Arabic diacritics, Quranic annotation marks, tatweel, and punctuation
_DIACRITICS_RE = re.compile(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u06DD\u06DE\u06E9]')
_NON_ARABIC_RE = re.compile(r'[^\u0621-\u063A\u0641-\u064A\s]+')
_BASMALAH_NORM = 'بسم الله الرحمن الرحيم'


def normalize_ar(text: str) -> str:
    if not text:
        return ''
    s = _DIACRITICS_RE.sub('', text)
    s = (
        s.replace('ٱ', 'ا')
        .replace('أ', 'ا')
        .replace('إ', 'ا')
        .replace('آ', 'ا')
        .replace('ى', 'ي')
        .replace('ة', 'ه')
        .replace('ؤ', 'و')
        .replace('ئ', 'ي')
        .replace('گ', 'ك')
    )
    s = _NON_ARABIC_RE.sub(' ', s)
    return re.sub(r'\s+', ' ', s).strip()


def word_sim(a: str, b: str) -> float:
    if a == b:
        return 1.0
    if not a or not b:
        return 0.0
    if a in b or b in a:
        return min(len(a), len(b)) / max(len(a), len(b)) * 0.92
    return difflib.SequenceMatcher(None, a, b).ratio()


def align_words_banded(
    ref_words: List[str],
    hyp_words: List[Tuple[str, float, float]],
) -> Tuple[List[Optional[Tuple[float, float]]], float]:
    """Banded monotonic DP aligning N reference words to M Whisper timestamped words.

    Returns:
      - matched: list of length N with (start_s, end_s) or None for unmatched words
      - match_ratio: fraction of reference words matched with strong similarity
    """
    n = len(ref_words)
    m = len(hyp_words)
    if n == 0 or m == 0:
        return [None] * n, 0.0

    # Band width scales safely with surah length (fast even for Al-Baqarah's ~6,100 words)
    band = max(45, int(max(n, m) * 0.09))
    ratio = m / n

    # Sparse DP storing only active band cells per row
    # dp[j] = best score at current row i, col j; backptr[i][j] = action (0=diag, 1=up/skip-ref, 2=left/skip-hyp)
    neg_inf = -1e9
    skip_ref_pen = -0.35
    skip_hyp_pen = -0.25

    prev_dp: Dict[int, float] = {0: 0.0}
    j_end0 = min(m, band)
    for j in range(1, j_end0 + 1):
        prev_dp[j] = j * skip_hyp_pen

    backptrs: List[Dict[int, int]] = [{}] * (n + 1)
    backptrs[0] = {j: 2 for j in range(1, j_end0 + 1)}

    for i in range(1, n + 1):
        center = int(round(i * ratio))
        j_lo = max(0, center - band)
        j_hi = min(m, center + band)
        curr_dp: Dict[int, float] = {}
        curr_bp: Dict[int, int] = {}
        rw = ref_words[i - 1]

        for j in range(j_lo, j_hi + 1):
            best = neg_inf
            bp = 1

            # Up: skip reference word
            if j in prev_dp:
                cand = prev_dp[j] + skip_ref_pen
                if cand > best:
                    best = cand
                    bp = 1

            # Left: skip hypothesis word
            if (j - 1) in curr_dp:
                cand = curr_dp[j - 1] + skip_hyp_pen
                if cand > best:
                    best = cand
                    bp = 2

            # Diag: align ref[i-1] with hyp[j-1]
            if j > 0 and (j - 1) in prev_dp:
                sim = word_sim(rw, hyp_words[j - 1][0])
                # Reward strong matches, mildly penalize mismatches
                score = (sim * 1.6) - 0.45
                cand = prev_dp[j - 1] + score
                if cand > best:
                    best = cand
                    bp = 0

            curr_dp[j] = best
            curr_bp[j] = bp

        prev_dp = curr_dp
        backptrs[i] = curr_bp

    # Backtrack from (n, best_j near m)
    best_j = m if m in prev_dp else max(prev_dp.keys(), key=lambda k: prev_dp[k])
    matched: List[Optional[Tuple[float, float]]] = [None] * n
    strong_matches = 0
    i, j = n, best_j
    while i > 0 or j > 0:
        bp = backptrs[i].get(j)
        if bp is None:
            if i > 0:
                i -= 1
            else:
                j -= 1
            continue
        if bp == 0 and i > 0 and j > 0:
            sim = word_sim(ref_words[i - 1], hyp_words[j - 1][0])
            if sim >= 0.48:
                matched[i - 1] = (hyp_words[j - 1][1], hyp_words[j - 1][2])
                strong_matches += 1
            i -= 1
            j -= 1
        elif bp == 1 and i > 0:
            i -= 1
        elif bp == 2 and j > 0:
            j -= 1
        else:
            break

    return matched, strong_matches / n


def build_ayah_timings(
    surah_number: int,
    ayahs: List[dict],
    hyp_words: List[Tuple[str, float, float]],
    duration_sec: float,
) -> Tuple[List[List[int]], float]:
    """Maps aligned word timestamps back to exact [ayahNumber, startMs, endMs] rows."""
    ref_words: List[str] = []
    word_to_ayah: List[int] = []  # 0 = optional basmalah before ayah 1

    # Surahs 2..114 (except 9 At-Tawbah) are recited with Basmalah before Ayah 1.
    # Check whether Ayah 1 in allQuran.json already includes Basmalah.
    first_norm = normalize_ar(ayahs[0]['text'])
    has_basmalah_in_text = first_norm.startswith(_BASMALAH_NORM)
    if surah_number not in (1, 9) and not has_basmalah_in_text:
        for w in _BASMALAH_NORM.split():
            ref_words.append(w)
            word_to_ayah.append(0)

    ayah_word_spans: Dict[int, Tuple[int, int]] = {}
    for a in ayahs:
        num = int(a['numberInSurah'])
        text_norm = normalize_ar(a['text'])
        # If allQuran.json glued Basmalah to Ayah 1 in Surah 2..114, split it cleanly as ayah 0
        if surah_number not in (1, 9) and num == 1 and text_norm.startswith(_BASMALAH_NORM):
            rest = text_norm[len(_BASMALAH_NORM):].strip()
            if rest:
                for w in _BASMALAH_NORM.split():
                    ref_words.append(w)
                    word_to_ayah.append(0)
                text_norm = rest
        words = text_norm.split()
        if not words:
            words = ['ا']
        start_idx = len(ref_words)
        for w in words:
            ref_words.append(w)
            word_to_ayah.append(num)
        ayah_word_spans[num] = (start_idx, len(ref_words) - 1)

    matched, match_ratio = align_words_banded(ref_words, hyp_words)

    # Interpolate timestamps for any unmatched words using nearest left/right matched anchors
    n = len(ref_words)
    starts: List[float] = [0.0] * n
    ends: List[float] = [0.0] * n
    known = [idx for idx, val in enumerate(matched) if val is not None]

    if not known:
        # Pure proportional fallback if audio failed transcription
        for idx in range(n):
            starts[idx] = (idx / n) * duration_sec
            ends[idx] = ((idx + 1) / n) * duration_sec
    else:
        for idx in known:
            starts[idx], ends[idx] = matched[idx]  # type: ignore[misc]
        # Leading unmatched
        first_k = known[0]
        if first_k > 0:
            t0 = max(0.0, starts[first_k] - first_k * 0.35)
            step = (starts[first_k] - t0) / first_k
            for idx in range(first_k):
                starts[idx] = t0 + idx * step
                ends[idx] = t0 + (idx + 1) * step
        # Gaps between anchors
        for a_idx, b_idx in zip(known, known[1:]):
            gap = b_idx - a_idx - 1
            if gap > 0:
                t_lo = ends[a_idx]
                t_hi = max(t_lo, starts[b_idx])
                step = (t_hi - t_lo) / gap
                for k in range(1, gap + 1):
                    starts[a_idx + k] = t_lo + (k - 1) * step
                    ends[a_idx + k] = t_lo + k * step
        # Trailing unmatched
        last_k = known[-1]
        rem = n - 1 - last_k
        if rem > 0:
            t_lo = ends[last_k]
            t_hi = max(t_lo, duration_sec)
            step = (t_hi - t_lo) / rem
            for k in range(1, rem + 1):
                starts[last_k + k] = t_lo + (k - 1) * step
                ends[last_k + k] = t_lo + k * step

    # Build monotonic [ayahNumber, startMs, endMs]
    dur_ms = int(round(duration_sec * 1000))
    rows: List[List[int]] = []
    prev_end_ms = 0
    for idx_a, a in enumerate(ayahs):
        num = int(a['numberInSurah'])
        w_start, w_end = ayah_word_spans[num]
        # Give tiny 80ms lead-in cushion so playback never clips the first consonant
        raw_start_ms = max(0, int(round(starts[w_start] * 1000)) - 80)
        raw_end_ms = min(dur_ms, int(round(ends[w_end] * 1000)))
        if idx_a == 0 and surah_number == 1:
            raw_start_ms = 0
        start_ms = max(prev_end_ms, raw_start_ms)
        end_ms = max(start_ms + 250, raw_end_ms)
        rows.append([num, start_ms, end_ms])
        prev_end_ms = end_ms

    # Smooth boundaries so end_ms of ayah i meets start_ms of ayah i+1 cleanly
    for k in range(len(rows) - 1):
        rows[k][2] = rows[k + 1][1]
    if rows:
        rows[-1][2] = max(rows[-1][1] + 250, dur_ms)

    return rows, match_ratio


def download_mp3(url: str, dest: str) -> None:
    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
    with urllib.request.urlopen(req, timeout=45) as resp, open(dest, 'wb') as out:
        while True:
            chunk = resp.read(65536)
            if not chunk:
                break
            out.write(chunk)


def decode_mp3_to_float32(mp3_path: str) -> np.ndarray:
    """Decode any MP3 cleanly to 16kHz mono float32 PCM via ffmpeg (avoids PyAV version quirks)."""
    cmd = [
        'ffmpeg',
        '-nostdin',
        '-v', 'error',
        '-i', mp3_path,
        '-f', 'f32le',
        '-ac', '1',
        '-ar', '16000',
        'pipe:1',
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
    return np.frombuffer(proc.stdout, dtype=np.float32).copy()


def save_atomic(path: str, payload: dict) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as fh:
        json.dump(payload, fh, ensure_ascii=False, separators=(',', ':'))
    os.replace(tmp, path)


def parse_surah_list(spec: str) -> List[int]:
    if not spec:
        return list(range(1, 115))
    out: List[int] = []
    for part in spec.split(','):
        part = part.strip()
        if '-' in part:
            lo, hi = part.split('-', 1)
            out.extend(range(int(lo), int(hi) + 1))
        elif part:
            out.append(int(part))
    return sorted({s for s in out if 1 <= s <= 114})


def main() -> None:
    parser = argparse.ArgumentParser(description='Align Quran surah MP3s to exact millisecond ayah timings')
    parser.add_argument('--reciter', default='yasser_salama_hadr')
    parser.add_argument('--base-url', default=DEFAULT_BASE_URL)
    parser.add_argument('--no-pad', action='store_true', help='Use 1.mp3 instead of 001.mp3')
    parser.add_argument('--model', default='small', help='faster-whisper model: tiny, base, small, medium')
    parser.add_argument('--device', default='auto', choices=['auto', 'cuda', 'cpu'])
    parser.add_argument('--surahs', default='', help='e.g. 1,36 or 1-114 (default: all 114)')
    parser.add_argument('--output', default=DEFAULT_OUTPUT)
    parser.add_argument('--force', action='store_true', help='Re-align surahs already present in output')
    args = parser.parse_args()

    from faster_whisper import WhisperModel
    import ctranslate2

    use_cuda = args.device == 'cuda' or (args.device == 'auto' and ctranslate2.get_cuda_device_count() > 0)
    device = 'cuda' if use_cuda else 'cpu'
    compute_type = 'float16' if use_cuda else 'int8'
    print(f'[init] Loading faster-whisper model="{args.model}" on device={device} ({compute_type})...', flush=True)
    try:
        model = WhisperModel(args.model, device=device, compute_type=compute_type)
    except Exception as err:
        if device == 'cuda':
            print(f'[warn] CUDA init failed ({err}); falling back to CPU int8...', flush=True)
            device = 'cpu'
            compute_type = 'int8'
            model = WhisperModel(args.model, device='cpu', compute_type='int8')
        else:
            raise

    with open(DEFAULT_QURAN_JSON, 'r', encoding='utf-8') as fh:
        quran_data = json.load(fh)
    surah_map = {int(s['number']): s for s in quran_data}

    # Load existing resumable output if present
    if os.path.exists(args.output):
        with open(args.output, 'r', encoding='utf-8') as fh:
            result = json.load(fh)
    else:
        result = {
            'reciter': args.reciter,
            'base_url': args.base_url,
            'model': args.model,
            'surahs': {},
        }

    targets = parse_surah_list(args.surahs)
    pending = [s for s in targets if args.force or str(s) not in result['surahs']]
    print(f'[plan] Target surahs: {len(targets)} | Already done: {len(targets) - len(pending)} | Remaining: {len(pending)}', flush=True)

    t_global = time.time()
    with tempfile.TemporaryDirectory(prefix='quran_align_') as tmp_dir:
        for idx, s_num in enumerate(pending, 1):
            surah = surah_map[s_num]
            code = str(s_num) if args.no_pad else f'{s_num:03d}'
            url = f'{args.base_url}{code}.mp3'
            mp3_path = os.path.join(tmp_dir, f'{code}.mp3')

            t0 = time.time()
            try:
                download_mp3(url, mp3_path)
                audio_np = decode_mp3_to_float32(mp3_path)
                segments, info = model.transcribe(
                    audio_np,
                    language='ar',
                    word_timestamps=True,
                    vad_filter=True,
                    vad_parameters={'min_silence_duration_ms': 250},
                    initial_prompt='بسم الله الرحمن الرحيم',
                    beam_size=1,
                    condition_on_previous_text=False,
                )
                hyp_words: List[Tuple[str, float, float]] = []
                for seg in segments:
                    if not seg.words:
                        continue
                    for w in seg.words:
                        nw = normalize_ar(w.word)
                        if nw:
                            for tok in nw.split():
                                hyp_words.append((tok, float(w.start), float(w.end)))

                rows, match_ratio = build_ayah_timings(
                    s_num,
                    surah['ayahs'],
                    hyp_words,
                    float(info.duration),
                )
                result['surahs'][str(s_num)] = rows
                save_atomic(args.output, result)

                elapsed = time.time() - t0
                speed = info.duration / max(elapsed, 0.1)
                print(
                    f'[{idx:3d}/{len(pending):3d}] Surah {s_num:3d} ({len(rows):3d} ayahs, {info.duration:6.1f}s) '
                    f'-> aligned in {elapsed:5.1f}s ({speed:4.1f}x) | match={match_ratio*100:5.1f}%',
                    flush=True,
                )
            except Exception as err:
                print(f'[ERR] Surah {s_num:3d} failed: {err}', flush=True)
            finally:
                if os.path.exists(mp3_path):
                    try:
                        os.remove(mp3_path)
                    except OSError:
                        pass

    total_min = (time.time() - t_global) / 60.0
    size_kb = os.path.getsize(args.output) / 1024.0 if os.path.exists(args.output) else 0
    print(f'[done] Completed {len(result["surahs"])}/114 surahs in {total_min:.1f} min -> {args.output} ({size_kb:.1f} KB)', flush=True)


if __name__ == '__main__':
    main()
