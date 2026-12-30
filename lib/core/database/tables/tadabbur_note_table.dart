class TadabburNoteTable {
  TadabburNoteTable._();

  static const String tableName = 'TadabburNotes';
  static const String colId = 'id';
  static const String colSurahNumber = 'surah_number';
  static const String colAyahNumber = 'ayah_number';
  static const String colPageNumber = 'page_number';
  static const String colSurahName = 'surah_name';
  static const String colAyahText = 'ayah_text';
  static const String colNoteText = 'note_text';
  static const String colTag = 'tag';
  static const String colCreatedAt = 'created_at';
  static const String colUpdatedAt = 'updated_at';

  static const String onCreateString = '''
CREATE TABLE IF NOT EXISTS $tableName (
  $colId INTEGER PRIMARY KEY AUTOINCREMENT,
  $colSurahNumber INTEGER NOT NULL,
  $colAyahNumber INTEGER NOT NULL,
  $colPageNumber INTEGER NOT NULL,
  $colSurahName TEXT NOT NULL,
  $colAyahText TEXT NOT NULL,
  $colNoteText TEXT NOT NULL,
  $colTag TEXT NOT NULL,
  $colCreatedAt TEXT NOT NULL,
  $colUpdatedAt TEXT NOT NULL
)
''';
}
