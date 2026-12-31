import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/title.dart';

class VaultDb {
  Future<Database> open() => openDatabase(
    'cinevault.db',
    version: 1,
    onCreate: (db, version) => db.execute(
      'CREATE TABLE titles (id TEXT PRIMARY KEY, payload TEXT NOT NULL)',
    ),
  );
  Future<List<Entry>> read() async {
    final rows = await (await open()).query('titles', orderBy: 'rowid DESC');
    return [
      for (final row in rows)
        Entry.fromJson(jsonDecode(row['payload'] as String)),
    ];
  }

  Future<void> write(Entry entry) async {
    final db = await open();
    if (entry.empty) {
      await db.delete('titles', where: 'id = ?', whereArgs: [entry.film.key]);
    } else {
      await db.insert('titles', {
        'id': entry.film.key,
        'payload': jsonEncode(entry.toJson()),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }
}
