"""Idempotently enriches assets/database/quran/mushaf_qiraat.db for Phase 4 (v8):

Adds the indexed `mutashabihat` table containing deterministically computed
similar Quran verse pairs (exact, opening, ending, similar) with exact Uthmani
diacritized Hafs verse text reconstructed from `mushaf_words`.

Usage:
  python scripts/build_phase4_enrichment_db.py
"""
from collections import defaultdict
import os
import sqlite3
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
DB_PATH = os.path.join(ROOT, 'assets', 'database', 'quran', 'mushaf_qiraat.db')
MAX_MATCHES_PER_AYAH = 6
MAX_DB_SIZE_MB = 24.0


def longest_common_phrase(toks_a, toks_b):
    """Returns the longest contiguous shared normalized phrase between two token lists."""
    len_a, len_b = len(toks_a), len(toks_b)
    if len_a == 0 or len_b == 0:
        return ''
    best_len = 0
    best_end = 0
    prev = [0] * (len_b + 1)
    for i in range(1, len_a + 1):
        curr = [0] * (len_b + 1)
        ta = toks_a[i - 1]
        for j in range(1, len_b + 1):
            if ta == toks_b[j - 1]:
                val = prev[j - 1] + 1
                curr[j] = val
                if val > best_len:
                    best_len = val
                    best_end = i
        prev = curr
    if best_len == 0:
        return ''
    return ' '.join(toks_a[best_end - best_len:best_end])


def classify_pair(toks_a, toks_b):
    if toks_a == toks_b:
        return 'exact'
    if len(toks_a) >= 3 and len(toks_b) >= 3 and toks_a[:3] == toks_b[:3]:
        return 'opening'
    if len(toks_a) >= 3 and len(toks_b) >= 3 and toks_a[-3:] == toks_b[-3:]:
        return 'ending'
    return 'similar'


def main():
    if not os.path.exists(DB_PATH):
        raise SystemExit(f'Database not found: {DB_PATH}')

    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    # 1. Reconstruct full Uthmani Hafs text per (surah, ayah)
    uthmani_words = defaultdict(list)
    for surah, ayah, text in cur.execute(
        '''
        SELECT surah_number, ayah_number, hafs_text
        FROM mushaf_words
        WHERE is_ayah_end = 0
        ORDER BY surah_number ASC, ayah_number ASC, word_index_in_ayah ASC
        '''
    ):
        if text:
            uthmani_words[(surah, ayah)].append(text.strip())

    # 2. Load cleaned ayah texts and page numbers from tafseer_muyassar
    ayahs = []
    for surah, ayah, page, clean in cur.execute(
        '''
        SELECT surah_number, ayah_number, page, ayah_clean
        FROM tafseer_muyassar
        ORDER BY surah_number ASC, ayah_number ASC
        '''
    ):
        toks = (clean or '').split()
        if len(toks) < 2:
            continue
        uthmani_text = ' '.join(uthmani_words.get((surah, ayah), []))
        if not uthmani_text:
            continue
        ayahs.append({
            'surah': surah,
            'ayah': ayah,
            'page': page,
            'toks': toks,
            'token_set': set(toks),
            'norm': ' '.join(toks),
            'uthmani': uthmani_text,
        })

    print(f'Loaded {len(ayahs)} ayahs for Mutashabihat indexing.')

    # 3. Build inverted indices
    exact_idx = defaultdict(list)
    open_idx = defaultdict(list)
    end_idx = defaultdict(list)
    trigram_idx = defaultdict(list)

    for i, item in enumerate(ayahs):
        toks = item['toks']
        if len(toks) >= 2:
            exact_idx[item['norm']].append(i)
        if len(toks) >= 4:
            open_idx[' '.join(toks[:3])].append(i)
            end_idx[' '.join(toks[-3:])].append(i)
            for j in range(len(toks) - 2):
                trigram_idx[' '.join(toks[j:j + 3])].append(i)

    # 4. Collect candidate pairs (undirected a < b)
    candidates = {}

    def register_pair(i, j, forced_cat=None):
        if i == j:
            return
        if i > j:
            i, j = j, i
        a, b = ayahs[i], ayahs[j]
        if a['surah'] == b['surah'] and abs(a['ayah'] - b['ayah']) <= 1:
            return
        if (i, j) in candidates:
            return

        wa, wb = a['token_set'], b['token_set']
        inter = len(wa & wb)
        union = len(wa | wb)
        jaccard = inter / union if union else 0.0
        min_len = min(len(wa), len(wb))
        containment = inter / min_len if min_len else 0.0

        cat = forced_cat or classify_pair(a['toks'], b['toks'])
        keep = False
        if cat == 'exact' and len(a['toks']) >= 2:
            keep = True
            jaccard = 1.0
        elif cat in ('opening', 'ending') and len(a['toks']) >= 4 and len(b['toks']) >= 4:
            keep = jaccard >= 0.42
        elif cat == 'similar':
            keep = (jaccard >= 0.50) or (inter >= 4 and containment >= 0.70 and len(a['toks']) >= 4 and len(b['toks']) >= 4)

        if not keep:
            return

        candidates[(i, j)] = (round(jaccard, 4), cat)

    for grp in exact_idx.values():
        if 2 <= len(grp) <= 40:
            for p in range(len(grp)):
                for q in range(p + 1, len(grp)):
                    register_pair(grp[p], grp[q], forced_cat='exact')

    for grp in open_idx.values():
        if 2 <= len(grp) <= 25:
            for p in range(len(grp)):
                for q in range(p + 1, len(grp)):
                    register_pair(grp[p], grp[q])

    for grp in end_idx.values():
        if 2 <= len(grp) <= 25:
            for p in range(len(grp)):
                for q in range(p + 1, len(grp)):
                    register_pair(grp[p], grp[q])

    for grp in trigram_idx.values():
        if 2 <= len(grp) <= 25:
            for p in range(len(grp)):
                for q in range(p + 1, len(grp)):
                    register_pair(grp[p], grp[q])

    # 5. Build symmetric adjacency list & keep top MAX_MATCHES_PER_AYAH per ayah
    #    (preferring distinct surahs first for Hifz discrimination value)
    adj = defaultdict(list)
    for (i, j), (sim, cat) in candidates.items():
        diff_surah_i = 1 if ayahs[i]['surah'] != ayahs[j]['surah'] else 0
        adj[i].append((j, sim, cat, diff_surah_i))
        adj[j].append((i, sim, cat, diff_surah_i))

    rows_to_insert = []
    cat_counts = defaultdict(int)
    phrase_cache = {}

    for i, matches in adj.items():
        matches.sort(key=lambda x: (x[3], x[1], 1 if x[2] == 'exact' else 0), reverse=True)
        top = matches[:MAX_MATCHES_PER_AYAH]
        a = ayahs[i]
        for j, sim, cat, _ in top:
            b = ayahs[j]
            key = (min(i, j), max(i, j))
            phrase = phrase_cache.get(key)
            if phrase is None:
                phrase = longest_common_phrase(a['toks'], b['toks'])
                phrase_cache[key] = phrase
            rows_to_insert.append((
                a['surah'], a['ayah'], a['page'],
                b['surah'], b['ayah'], b['page'],
                sim, cat, phrase,
                a['uthmani'], b['uthmani'],
            ))
            cat_counts[cat] += 1

    # 6. Recreate mutashabihat table and indexes
    cur.execute('DROP TABLE IF EXISTS mutashabihat')
    cur.execute(
        '''
        CREATE TABLE mutashabihat (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          surah_a INTEGER NOT NULL,
          ayah_a INTEGER NOT NULL,
          page_a INTEGER NOT NULL,
          surah_b INTEGER NOT NULL,
          ayah_b INTEGER NOT NULL,
          page_b INTEGER NOT NULL,
          similarity REAL NOT NULL,
          category TEXT NOT NULL,
          shared_phrase TEXT NOT NULL,
          ayah_a_text TEXT NOT NULL,
          ayah_b_text TEXT NOT NULL
        )
        '''
    )
    cur.executemany(
        '''
        INSERT INTO mutashabihat (
          surah_a, ayah_a, page_a,
          surah_b, ayah_b, page_b,
          similarity, category, shared_phrase,
          ayah_a_text, ayah_b_text
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        rows_to_insert,
    )
    cur.execute('CREATE INDEX idx_mutashabihat_ayah ON mutashabihat(surah_a, ayah_a)')
    cur.execute('CREATE INDEX idx_mutashabihat_surah ON mutashabihat(surah_a)')

    cur.execute(
        "INSERT OR REPLACE INTO metadata (key, value) VALUES ('phase4_schema_version', '8')"
    )
    conn.commit()
    cur.execute('VACUUM')
    conn.close()

    size_mb = os.path.getsize(DB_PATH) / (1024 * 1024)
    print(f'Inserted {len(rows_to_insert)} directed Mutashabihat rows covering {len(adj)} ayahs.')
    print(f'Categories: {dict(cat_counts)}')
    print(f'Final DB size: {size_mb:.2f} MB')
    if size_mb >= MAX_DB_SIZE_MB:
        raise SystemExit(f'DB size {size_mb:.2f} MB exceeded cap {MAX_DB_SIZE_MB} MB!')


if __name__ == '__main__':
    main()
