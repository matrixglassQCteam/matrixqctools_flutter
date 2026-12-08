import 'dart:convert';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class MeasurementStore {
  MeasurementStore._();

  static final MeasurementStore instance = MeasurementStore._();

  Database? _database;

  Future<Database> get _db async {
    if (_database != null) return _database!;
    final databasePath = path.join(await getDatabasesPath(), 'qctools.db');
    _database = await openDatabase(
      databasePath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE measurements (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category TEXT NOT NULL,
            time TEXT NOT NULL,
            data TEXT NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX measurements_category_time '
          'ON measurements(category, time)',
        );
      },
    );
    return _database!;
  }

  Future<int> save(String category, Map<String, dynamic> values) async {
    final db = await _db;
    final time = DateTime.now().toUtc().toIso8601String();
    final data = <String, dynamic>{
      ...values,
      'time': time,
      'category': category,
    };
    return db.insert('measurements', {
      'category': category,
      'time': time,
      'data': jsonEncode(data),
    });
  }

  Future<List<Map<String, dynamic>>> list(String category) async {
    final db = await _db;
    final rows = await db.query(
      'measurements',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'time ASC',
    );
    return rows.map((row) {
      final values = Map<String, dynamic>.from(
        jsonDecode(row['data']! as String) as Map,
      );
      values['id'] = row['id'];
      return values;
    }).toList();
  }

  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete('measurements', where: 'id = ?', whereArgs: [id]);
  }
}
