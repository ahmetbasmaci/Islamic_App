"""Consolidates ALL remaining JSON database assets into unified SQLite:
assets/database/quran/mushaf_qiraat.db (schema v9).

Tables created/refreshed:
  - quran_ayahs        (from assets/database/quran/allQuran.json)
  - azkar              (from assets/database/azkar/allazkar.json)
  - allah_names        (from assets/database/azkar/allahNames.json)
  - tafseers_catalog   (from assets/database/tafseer/tafseers_manager.json)
  - app_json_blobs     (from kufi_to_madani_ayah_map.json & yasser_salama_hadr_timings.json)

Already verified inside mushaf_qiraat.db:
  - hadiths (1,895 rows)
  - page_first_ayahs (604 rows)
  - mushaf_lines, mushaf_words, ayah_diffs, tafseer_muyassar, quran_tafseer_fts, mutashabihat

Usage:
  python scripts/consolidate_all_json_to_sqlite.py
"""
import json
import os
import sqlite3

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
DB_PATH = os.path.join(ROOT, 'assets', 'database', 'quran', 'mushaf_qiraat.db')

QURAN_JSON = os.path.join(ROOT, 'assets', 'database', 'quran', 'allQuran.json')
AZKAR_JSON = os.path.join(ROOT, 'assets', 'database', 'azkar', 'allazkar.json')
ALLAH_NAMES_JSON = os.path.join(ROOT, 'assets', 'database', 'azkar', 'allahNames.json')
TAFSEERS_JSON = os.path.join(ROOT, 'assets', 'database', 'tafseer', 'tafseers_manager.json')
KUFI_MADANI_JSON = os.path.join(ROOT, 'assets', 'database', 'quran', 'kufi_to_madani_ayah_map.json')
YASSER_HADR_JSON = os.path.join(ROOT, 'assets', 'database', 'quran', 'yasser_salama_hadr_timings.json')

MAX_DB_SIZE_MB = 25.0


def parse_sajda(raw):
    if isinstance(raw, bool):
        return 1 if raw else 0
    if isinstance(raw, dict):
        return 1
    if isinstance(raw, (int, float)):
        return 1 if raw != 0 else 0
    return 0


def parse_count(raw):
    if raw is None:
        return 1
    if isinstance(raw, str):
        raw = raw.strip()
        return int(raw) if raw.isdigit() else 1
    return int(raw)


def main():
    if not os.path.exists(DB_PATH):
        raise SystemExit(f'Database not found: {DB_PATH}')

    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    # 1. Verify existing hadiths & page_first_ayahs tables are populated
    hadiths_count = cur.execute('SELECT COUNT(*) FROM hadiths').fetchone()[0]
    first_ayahs_count = cur.execute('SELECT COUNT(*) FROM page_first_ayahs').fetchone()[0]
    if hadiths_count < 1000 or first_ayahs_count != 604:
        raise SystemExit(
            f'Expected hadiths>=1000 and page_first_ayahs==604, got {hadiths_count}, {first_ayahs_count}'
        )

    # 2. quran_ayahs (from allQuran.json)
    with open(QURAN_JSON, 'r', encoding='utf-8') as fh:
        surahs = json.load(fh)
    cur.execute('DROP TABLE IF EXISTS quran_ayahs')
    cur.execute(
        '''
        CREATE TABLE quran_ayahs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          surah_number INTEGER NOT NULL,
          surah_name TEXT NOT NULL,
          number_in_quran INTEGER NOT NULL,
          ayah_number INTEGER NOT NULL,
          text TEXT NOT NULL,
          juz INTEGER NOT NULL,
          page INTEGER NOT NULL,
          have_sajda INTEGER NOT NULL DEFAULT 0,
          is_basmalah INTEGER NOT NULL DEFAULT 0
        )
        '''
    )
    ayah_rows = []
    non_basmalah = 0
    sajda_count = 0
    for s in surahs:
        s_num = int(s['number'])
        s_name = str(s['name'])
        for a in s['ayahs']:
            a_num = int(a['numberInSurah'])
            in_quran = int(a.get('numberInQuran', a.get('number', 0)))
            text = str(a.get('text', ''))
            juz = int(a.get('juz', 1))
            page = int(a.get('page', 1))
            sajda = parse_sajda(a.get('haveSajda', a.get('sajda', False)))
            is_basm = 1 if (a_num == 0 or 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ' == text.strip()) else 0
            if a_num > 0:
                non_basmalah += 1
            if sajda:
                sajda_count += 1
            ayah_rows.append((s_num, s_name, in_quran, a_num, text, juz, page, sajda, is_basm))
    cur.executemany(
        '''
        INSERT INTO quran_ayahs (
          surah_number, surah_name, number_in_quran, ayah_number,
          text, juz, page, have_sajda, is_basmalah
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        ayah_rows,
    )
    cur.execute('CREATE INDEX idx_quran_ayahs_surah ON quran_ayahs(surah_number, id)')
    cur.execute('CREATE INDEX idx_quran_ayahs_page ON quran_ayahs(page)')

    # 3. azkar (from allazkar.json)
    with open(AZKAR_JSON, 'r', encoding='utf-8') as fh:
        azkar_root = json.load(fh)
    cur.execute('DROP TABLE IF EXISTS azkar')
    cur.execute(
        '''
        CREATE TABLE azkar (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category TEXT NOT NULL,
          sort_order INTEGER NOT NULL,
          title TEXT NOT NULL,
          content TEXT NOT NULL,
          description TEXT NOT NULL,
          reference TEXT NOT NULL,
          count INTEGER NOT NULL DEFAULT 1,
          have_list INTEGER NOT NULL DEFAULT 0,
          list_json TEXT NOT NULL DEFAULT '[]'
        )
        '''
    )
    azkar_rows = []
    azkar_cats = 0
    for cat in azkar_root['allAzkar']:
        azkar_cats += 1
        cat_key = str(cat['zikrCategory'])
        for idx, item in enumerate(cat['azkarList']):
            have_list = 1 if item.get('haveList') else 0
            list_val = item.get('list') or []
            azkar_rows.append((
                cat_key,
                idx,
                str(item.get('title') or ''),
                str(item.get('content') or ''),
                str(item.get('description') or ''),
                str(item.get('reference') or ''),
                parse_count(item.get('count')),
                have_list,
                json.dumps(list_val, ensure_ascii=False),
            ))
    cur.executemany(
        '''
        INSERT INTO azkar (
          category, sort_order, title, content, description,
          reference, count, have_list, list_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        azkar_rows,
    )
    cur.execute('CREATE INDEX idx_azkar_category ON azkar(category, sort_order)')

    # 4. allah_names (from allahNames.json)
    with open(ALLAH_NAMES_JSON, 'r', encoding='utf-8') as fh:
        names_root = json.load(fh)
    cur.execute('DROP TABLE IF EXISTS allah_names')
    cur.execute(
        '''
        CREATE TABLE allah_names (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sort_order INTEGER NOT NULL,
          name TEXT NOT NULL,
          content TEXT NOT NULL
        )
        '''
    )
    name_rows = [
        (idx, str(item['name']), str(item['content']))
        for idx, item in enumerate(names_root['list'])
    ]
    cur.executemany(
        'INSERT INTO allah_names (sort_order, name, content) VALUES (?, ?, ?)',
        name_rows,
    )

    # 5. tafseers_catalog (from tafseers_manager.json)
    with open(TAFSEERS_JSON, 'r', encoding='utf-8') as fh:
        tafseers_list = json.load(fh)
    cur.execute('DROP TABLE IF EXISTS tafseers_catalog')
    cur.execute(
        '''
        CREATE TABLE tafseers_catalog (
          id INTEGER PRIMARY KEY,
          name TEXT NOT NULL,
          language TEXT NOT NULL,
          author TEXT NOT NULL,
          book_name TEXT NOT NULL
        )
        '''
    )
    tafseer_rows = [
        (
            int(t['id']),
            str(t['name']),
            str(t['language']),
            str(t.get('author') or ''),
            str(t.get('book_name') or t['name']),
        )
        for t in tafseers_list
    ]
    cur.executemany(
        '''
        INSERT INTO tafseers_catalog (id, name, language, author, book_name)
        VALUES (?, ?, ?, ?, ?)
        ''',
        tafseer_rows,
    )

    # 6. app_json_blobs (kufi_to_madani_ayah_map & yasser_salama_hadr_timings)
    cur.execute('DROP TABLE IF EXISTS app_json_blobs')
    cur.execute(
        '''
        CREATE TABLE app_json_blobs (
          key TEXT PRIMARY KEY,
          json_value TEXT NOT NULL
        )
        '''
    )
    with open(KUFI_MADANI_JSON, 'r', encoding='utf-8') as fh:
        kufi_raw = json.dumps(json.load(fh), ensure_ascii=False, separators=(',', ':'))
    with open(YASSER_HADR_JSON, 'r', encoding='utf-8') as fh:
        yasser_raw = json.dumps(json.load(fh), ensure_ascii=False, separators=(',', ':'))
    cur.executemany(
        'INSERT INTO app_json_blobs (key, json_value) VALUES (?, ?)',
        [
            ('kufi_to_madani_ayah_map', kufi_raw),
            ('yasser_salama_hadr_timings', yasser_raw),
        ],
    )

    # 7. Bump schema metadata to v9
    cur.execute(
        "INSERT OR REPLACE INTO metadata (key, value) VALUES ('phase4_schema_version', '9')"
    )
    conn.commit()
    cur.execute('VACUUM')
    conn.close()

    size_mb = os.path.getsize(DB_PATH) / (1024 * 1024)
    print(f'quran_ayahs: {len(ayah_rows)} rows ({len(surahs)} surahs, {non_basmalah} ayahs > 0, {sajda_count} sajdas)')
    print(f'hadiths: {hadiths_count} rows')
    print(f'page_first_ayahs: {first_ayahs_count} rows')
    print(f'azkar: {len(azkar_rows)} rows across {azkar_cats} categories')
    print(f'allah_names: {len(name_rows)} rows')
    print(f'tafseers_catalog: {len(tafseer_rows)} rows')
    print(f'app_json_blobs: 2 rows')
    print(f'Final DB size: {size_mb:.2f} MB')
    if size_mb >= MAX_DB_SIZE_MB:
        raise SystemExit(f'DB size {size_mb:.2f} MB exceeded cap {MAX_DB_SIZE_MB} MB!')


if __name__ == '__main__':
    main()
