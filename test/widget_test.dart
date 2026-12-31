import 'dart:convert';

import 'package:cinevault/main.dart';
import 'package:cinevault/models/title.dart';
import 'package:cinevault/providers/vault.dart';
import 'package:cinevault/services/catalog.dart';
import 'package:cinevault/services/database.dart';
import 'package:cinevault/services/preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class MemoryDb extends VaultDb {
  final data = <String, String>{};
  @override
  Future<List<Entry>> read() async => [
    for (final row in data.values) Entry.fromJson(jsonDecode(row)),
  ];
  @override
  Future<void> write(Entry entry) async {
    if (entry.empty) {
      data.remove(entry.film.key);
    } else {
      data[entry.film.key] = jsonEncode(entry.toJson());
    }
  }
}

void main() {
  test('preview TV filter and details do not require credentials', () async {
    final api = Catalog(
      MockClient((_) async => throw StateError('Unexpected network request')),
      token: '',
    );
    final results = await api.browse('tv', 'sever', 18, 1);
    final show = await api.details(results.$1.single);
    expect(show.name, 'Severance');
    expect(show.seasons.first['episode_count'], 9);
  });
  test('authentication error never includes token or response body', () async {
    final api = Catalog(
      MockClient((_) async => http.Response('sensitive', 401)),
      token: 'sample',
    );
    try {
      await api.shelf('movie/popular');
      fail('Expected rejection');
    } on FormatException catch (e) {
      expect(failure(e), 'Check your TMDB read token and restart CineVault.');
    }
  });

  test('library survives reload and removes cleared records', () async {
    final db = MemoryDb();
    final vault = Vault(db);
    await vault.load();
    final film = examples[1];
    expect(
      await vault.change(film, (e) {
        e.rating = 4;
        e.favourite = true;
        e.episodes['1/2'] = DateTime(2025);
        e.setStatus(Status.completed);
      }),
      isTrue,
    );
    final restored = Vault(db);
    await restored.load();
    final entry = restored.entries[film.key]!;
    expect(entry.rating, 4);
    expect(entry.favourite, isTrue);
    expect(entry.activity.length, 19);
    expect(entry.activity.first, DateTime(2025));
    await restored.change(film, (e) {
      e.rating = 0;
      e.favourite = false;
      e.episodes.clear();
      e.setStatus(Status.none);
    });
    expect(db.data, isEmpty);
  });
  test('query and genre combine without losing pagination', () async {
    final api = Catalog(
      MockClient((req) async {
        expect(req.url.path, '/3/search/tv');
        expect(req.url.queryParameters, {'page': '2', 'query': 'a & b'});
        expect(req.headers['Authorization'], 'Bearer sample');
        return http.Response(
          '{"total_pages":3,"results":[{"id":1,"genre_ids":[10765]},{"id":2,"genre_ids":[18]}]}',
          200,
        );
      }),
      token: 'sample',
    );
    final result = await api.browse('tv', 'a & b', 878, 2);
    expect(result.$1.single.key, 'tv/1');
    expect(result.$2, isTrue);
  });
  testWidgets('open a title, complete it and check stats on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vault = Vault(MemoryDb());
    await vault.load();
    final api = Catalog(
      MockClient((req) async {
        const movie = {
          'id': 4,
          'media_type': 'movie',
          'title': 'Moon',
          'runtime': 97,
          'genres': [
            {'name': 'Drama'},
          ],
        };
        return http.Response(
          jsonEncode(
            req.url.path.endsWith('/4')
                ? movie
                : {
                    'results': [movie],
                    'total_pages': 1,
                  },
          ),
          200,
        );
      }),
      token: 'sample',
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider.value(value: api),
          ChangeNotifierProvider.value(value: vault),
        ],
        child: const CineVault(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to watchlist'));
    await tester.pumpAndSettle();
    expect(vault.entries['movie/4']!.status, Status.watchlist);
    await tester.tap(find.text('View details'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Completed'));
    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(vault.entries['movie/4']!.status, Status.completed);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('1h 37m'), findsOneWidget);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Moon'), findsOneWidget);
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Moo');
    await tester.pump(const Duration(milliseconds: 401));
    await tester.pumpAndSettle();
    expect(find.text('Moon'), findsOneWidget);
    await tester.tap(find.text('Moon'));
    await tester.pumpAndSettle();
    expect(find.text('Synopsis'), findsOneWidget);
  });
}
