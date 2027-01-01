import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:zad_almumin/core/database/tables/allah_names_favorite_table.dart';
import 'package:zad_almumin/core/database/tables/azkar_favorite_table.dart';

import '../helpers/printer_helper.dart';
import 'database_query_helper.dart';
import 'i_database_manager.dart';
import 'tables/tables.dart';

class DatabaseManager implements IDatabaseManager {
  static const int _databaseVersion = 3;
  static const String _databaseName = "zad-almumin.db";
  static Database? _database;
  static Future<Database>? _initFuture;
  static const String _databaseNotOpenErrorMessage = 'Error: Database is not open !!!';

  Future<Database> get _getDatabase async {
    if (_database != null && _database!.isOpen) return _database!;
    _initFuture ??= _initDB().then((db) {
      _database = db;
      return db;
    }).catchError((Object e) {
      _initFuture = null;
      throw e;
    });
    return _initFuture!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    return await openDatabase(
      path,
      onCreate: (Database db, int version) async {
        //? Add new table creation here
        await onCreate(db, version, QuranFavoriteTable.onCreateString);
        await onCreate(db, version, HadithFavoriteTable.onCreateString);
        await onCreate(db, version, AzkarFavoriteTable.onCreateString);
        await onCreate(db, version, AllahNamesFavoriteTable.onCreateString);
        await onCreate(db, version, TadabburNoteTable.onCreateString);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        //? Add new table upgrade here
        await onUpgrade(db, oldVersion, newVersion, QuranFavoriteTable.tableName, QuranFavoriteTable.onCreateString);
        await onUpgrade(db, oldVersion, newVersion, HadithFavoriteTable.tableName, HadithFavoriteTable.onCreateString);
        await onUpgrade(db, oldVersion, newVersion, AzkarFavoriteTable.tableName, AzkarFavoriteTable.onCreateString);
        await onUpgrade(
            db, oldVersion, newVersion, AllahNamesFavoriteTable.tableName, AllahNamesFavoriteTable.onCreateString);
        await onUpgrade(db, oldVersion, newVersion, TadabburNoteTable.tableName, TadabburNoteTable.onCreateString);
      },
      version: _databaseVersion,
    );
  }

  @override
  Future<void> onCreate(Database db, int version, String creatString) async {
    try {
      await db.execute(creatString);
    } catch (e) {
      PrinterHelper.printError(e.toString());
      throw Exception('Error: Can\'nt create table !!! $e');
    }
  }

  /// Normalizes any `CREATE TABLE` DDL statement to idempotent
  /// `CREATE TABLE IF NOT EXISTS` without duplicating `IF NOT EXISTS`.
  @visibleForTesting
  static String ensureCreateTableIfNotExists(String createSql) {
    if (RegExp(r'CREATE\s+TABLE\s+IF\s+NOT\s+EXISTS\b', caseSensitive: false)
        .hasMatch(createSql)) {
      return createSql;
    }
    return createSql.replaceFirst(
      RegExp(r'CREATE\s+TABLE\s+', caseSensitive: false),
      'CREATE TABLE IF NOT EXISTS ',
    );
  }

  @override
  Future<void> onUpgrade(Database db, int oldVersion, int newVersion, String tableName, String creatString) async {
    final safeCreate = ensureCreateTableIfNotExists(creatString);
    await onCreate(db, newVersion, safeCreate);
  }

  @override
  Future<int> insert({
    required String tableName,
    required Map<String, dynamic> values,
  }) async {
    try {
      final db = await _getDatabase;
      if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
      return await db.insert(
        tableName,
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      PrinterHelper.printError(e.toString());
      throw Exception('Error: Can\'nt insert data into table !!! $e');
    }
  }

  @override
  Future<int> updateById({
    required String tableName,
    required Map<String, dynamic> values,
    required int id,
  }) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    return await db.update(
      tableName,
      values,
      where: 'id= ?',
      whereArgs: [id],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<int> deleteById({
    required String tableName,
    required int id,
  }) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    return await db.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<Map<String, dynamic>?> getRowById({
    required String tableName,
    required int id,
  }) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    final query = await db.query(
      tableName,
      where: "id = ?",
      whereArgs: [id],
      limit: 1,
    );

    if (query.isEmpty) return null;
    return query.first;
  }

  @override
  Future<List<Map<String, dynamic>>> getAllRows({required String tableName}) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    return await db.query(tableName, orderBy: 'id');
  }

  @override
  Future<List<Map<String, dynamic>>> getRowsWhere({
    required String tableName,
    required String column,
    required dynamic value,
  }) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    return await db.query(
      tableName,
      where: '$column = ?',
      whereArgs: [value],
    );
  }

  @override
  Future<Map<String, dynamic>> getFirstRowWhere({
    required String tableName,
    required String column,
    required dynamic value,
  }) async {
    var data = await getRowsWhere(tableName: tableName, column: column, value: value);
    if (data.isEmpty) return <String, dynamic>{};
    return data.first;
  }

  @override
  Future<List<Map<String, dynamic>>> rawQuery(String query) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    return await db.rawQuery(query);
  }

  @override
  Future<int> getRowCount({required String tableName}) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    int? count = Sqflite.firstIntValue(await db.rawQuery('${DatabaseQueryHelper.selectCountFrom} $tableName'));
    return count ?? -1;
  }

  @override
  Future<void> deleteDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);
    await deleteDatabase(path);
    _database = null;
    _initFuture = null;
  }

  @override
  Future<int> deleteRowsWhere({
    required String tableName,
    required String column,
    required dynamic value,
  }) async {
    final db = await _getDatabase;
    if (!db.isOpen) throw Exception(_databaseNotOpenErrorMessage);
    return await db.delete(
      tableName,
      where: '$column = ?',
      whereArgs: [value],
    );
  }

  @override
  Future<void> closeDatabase() async {
    PrinterHelper.print('Database is closed');
    if (_database != null) {
      await _database!.close();
      _database = null; // Ensure the reference is cleared to prevent leaks
      _initFuture = null;
    }
  }
}
