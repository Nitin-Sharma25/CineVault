import 'package:flutter/foundation.dart';

import '../models/title.dart';
import '../services/database.dart';

class Vault extends ChangeNotifier {
  final VaultDb db;
  Vault(this.db);
  final entries = <String, Entry>{};
  bool loading = true, failed = false, saving = false;
  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      final items = await db.read();
      entries
        ..clear()
        ..addEntries(items.map((e) => MapEntry(e.film.key, e)));
      failed = false;
    } catch (_) {
      failed = true;
    }
    loading = false;
    notifyListeners();
  }

  Future<bool> change(Film film, void Function(Entry) update) async {
    if (loading || failed || saving) {
      return false;
    }
    saving = true;
    final previous = entries[film.key];
    final next = previous == null
        ? Entry(film)
        : Entry.fromJson({...previous.toJson(), 'film': film.data});
    update(next);
    try {
      await db.write(next);
      entries.remove(film.key);
      if (!next.empty) {
        entries[film.key] = next;
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
