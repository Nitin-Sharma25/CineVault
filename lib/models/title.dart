typedef Json = Map<String, dynamic>;

class Film {
  final Json data;
  final String type;
  const Film(this.data, this.type);
  int get id => data['id'];
  String get key => '$type/$id';
  bool get tv => type == 'tv';
  String get label => tv ? 'Series' : 'Movie';
  String get name => data['title'] ?? data['name'] ?? 'Untitled';
  String get year => (data['release_date'] ?? data['first_air_date'] ?? '')
      .toString()
      .split('-')
      .first;
  String get score => (data['vote_average'] ?? 0) > 0
      ? (data['vote_average'] as num).toStringAsFixed(1)
      : '—';
  String? get poster => data['poster_path'];
  String? get backdrop => data['backdrop_path'] ?? poster;
  int get minutes =>
      data['runtime'] ??
      (data['episode_run_time'] as List?)?.firstOrNull ??
      data['last_episode_to_air']?['runtime'] ??
      0;
  List<String> get genres => [
    for (final g in data['genres'] ?? []) g['name'] as String,
  ];
  List<Json> get seasons => [
    for (final s in data['seasons'] ?? [])
      if (s['season_number'] > 0 && s['episode_count'] > 0) s as Json,
  ];
}

String duration(int minutes) =>
    minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';

enum Status { none, watchlist, watching, completed }

class Entry {
  final Film film;
  Status status = Status.none;
  bool favourite = false;
  int rating = 0;
  DateTime? finished;
  final episodes = <String, DateTime>{};
  Entry(this.film);
  bool get empty =>
      status == Status.none && !favourite && rating == 0 && episodes.isEmpty;
  void setStatus(Status value) {
    status = value;
    finished = value == Status.completed ? (finished ?? DateTime.now()) : null;
  }

  // A completed series includes unmarked episodes, counted on completion.
  Iterable<DateTime> get activity sync* {
    yield* episodes.values;
    if (finished != null) {
      final count = film.tv
          ? (film.data['number_of_episodes'] as int? ?? 0)
          : 1;
      for (int i = episodes.length; i < count; i++) {
        yield finished!;
      }
    }
  }

  Json toJson() => {
    'type': film.type,
    'film': film.data,
    'status': status.name,
    'favourite': favourite,
    'rating': rating,
    'finished': finished?.toIso8601String(),
    'episodes': episodes.map((k, v) => MapEntry(k, v.toIso8601String())),
  };
  factory Entry.fromJson(Json map) => Entry(Film(map['film'], map['type']))
    ..status = Status.values.byName(map['status'])
    ..favourite = map['favourite']
    ..rating = map['rating']
    ..finished = DateTime.tryParse(map['finished'] ?? '')
    ..episodes.addAll(
      (map['episodes'] as Json).map((k, v) => MapEntry(k, DateTime.parse(v))),
    );
}
