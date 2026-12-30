import 'package:zad_almumin/core/database/i_database_manager.dart';
import 'package:zad_almumin/core/database/tables/tadabbur_note_table.dart';

import '../../domain/entities/tadabbur_note.dart';

abstract class ITadabburLocalDataSource {
  Future<List<TadabburNote>> getAllNotes();
  Future<int> insertNote(TadabburNote note, {bool preserveId = false});
  Future<void> updateNote(TadabburNote note);
  Future<void> deleteNote(int id);
}

class TadabburLocalDataSource implements ITadabburLocalDataSource {
  final IDatabaseManager _databaseManager;

  TadabburLocalDataSource({required IDatabaseManager databaseManager})
      : _databaseManager = databaseManager;

  @override
  Future<List<TadabburNote>> getAllNotes() async {
    final rows = await _databaseManager.getAllRows(
      tableName: TadabburNoteTable.tableName,
    );
    final list = rows.map(TadabburNote.fromMap).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<int> insertNote(TadabburNote note, {bool preserveId = false}) {
    return _databaseManager.insert(
      tableName: TadabburNoteTable.tableName,
      values: note.toMap(includeId: preserveId),
    );
  }

  @override
  Future<void> updateNote(TadabburNote note) async {
    final id = note.id;
    if (id == null) return;
    await _databaseManager.updateById(
      tableName: TadabburNoteTable.tableName,
      values: note.toMap(includeId: false),
      id: id,
    );
  }

  @override
  Future<void> deleteNote(int id) async {
    await _databaseManager.deleteById(
      tableName: TadabburNoteTable.tableName,
      id: id,
    );
  }
}
