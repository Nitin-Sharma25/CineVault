import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/title.dart';
import 'preview.dart';

const shelves = {
  'Trending now': 'trending/all/week',
  'Popular movies': 'movie/popular',
  'Upcoming': 'movie/upcoming',
  'Top rated series': 'tv/top_rated',
};
const filters = {
  'All genres': 0,
  'Drama': 18,
  'Comedy': 35,
  'Crime': 80,
  'Mystery': 9648,
  'Animation': 16,
  'Documentary': 99,
  'Action': 28,
  'Sci-Fi': 878,
};

class Catalog {
  final http.Client client;
  final String token;
  Catalog(
    this.client, {
    this.token = const String.fromEnvironment('TMDB_READ_TOKEN'),
  });
  bool get preview => token.isEmpty || token.startsWith('YOUR_');
  Future<Json> fetch(
    String path, [
    Map<String, String> params = const {},
  ]) async {
    final response = await client
        .get(
          Uri.https('api.themoviedb.org', '/3/$path', params),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 14));
    if (response.statusCode == 401) {
      throw const FormatException(
        'Check your TMDB read token and restart CineVault.',
      );
    }
    if (response.statusCode != 200) {
      throw const FormatException('TMDB is unavailable. Try again shortly.');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  List<Film> parse(Json data, String type) => [
    for (final row in data['results'] ?? [])
      if (row['media_type'] != 'person') Film(row, row['media_type'] ?? type),
  ];
  Future<List<Film>> shelf(String path) async {
    if (preview) {
      return examples
          .where((f) => path.startsWith('trending') || path.startsWith(f.type))
          .toList();
    }
    return parse(await fetch(path), path.split('/').first);
  }

  Future<Film> details(Film film) async {
    if (preview) {
      return film;
    }
    return Film(
      await fetch(film.key, {
        'append_to_response': 'credits,videos,recommendations',
      }),
      film.type,
    );
  }

  Future<(List<Film>, bool)> browse(
    String type,
    String query,
    int genre,
    int page,
  ) async {
    if (type == 'tv') {
      genre = const {28: 10759, 878: 10765}[genre] ?? genre;
    }
    if (preview) {
      return (
        examples
            .where(
              (f) =>
                  f.type == type &&
                  f.name.toLowerCase().contains(query.toLowerCase()) &&
                  (genre == 0 || f.data['genres'].any((g) => g['id'] == genre)),
            )
            .toList(),
        false,
      );
    }
    final result = await fetch(
      query.isEmpty ? 'discover/$type' : 'search/$type',
      {
        'page': '$page',
        if (query.isNotEmpty) 'query': query,
        if (query.isEmpty && genre != 0) 'with_genres': '$genre',
      },
    );
    // TMDB search doesn't accept with_genres. Filter every returned page.
    return (
      parse(result, type)
          .where(
            (f) =>
                genre == 0 ||
                (f.data['genre_ids'] as List? ?? []).contains(genre),
          )
          .toList(),
      page < 500 && page < (result['total_pages'] ?? 0),
    );
  }
}

String failure(Object? error) =>
    error is FormatException && error.message.startsWith(RegExp('Check|TMDB'))
    ? error.message
    : 'Couldn’t reach TMDB. Check your connection.';
