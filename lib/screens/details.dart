import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/title.dart';
import '../services/catalog.dart';
import '../providers/vault.dart';
import '../widgets/ui.dart';

class Details extends StatefulWidget {
  final Film film;
  final Object tag;
  const Details(this.film, this.tag, {super.key});
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  late Future<Film> request;
  void reload() => request = context.read<Catalog>().details(widget.film);
  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> trailer(String key) async {
    try {
      if (await launchUrl(
        Uri.https('www.youtube.com', '/watch', {'v': key}),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
    if (mounted) {
      message(context, 'Unable to open YouTube.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vault = context.watch<Vault>();
    final entry = vault.entries[widget.film.key];
    final api = context.read<Catalog>();
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.only(left: 10),
          child: IconButton.filledTonal(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            style: IconButton.styleFrom(backgroundColor: Colors.black54),
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
        ),
      ),
      body: FutureBuilder(
        future: request,
        builder: (context, s) {
          final f = s.data ?? entry?.film ?? widget.film;
          final ready = s.hasData || entry != null;
          final videos = (f.data['videos']?['results'] as List? ?? []).where(
            (v) => v['site'] == 'YouTube' && v['type'] == 'Trailer',
          );
          final cast = (f.data['credits']?['cast'] as List? ?? [])
              .take(12)
              .toList();
          final related = api.parse(
            f.data['recommendations'] ?? <String, dynamic>{},
            f.type,
          );
          return ListView(
            padding: const EdgeInsets.only(bottom: 70),
            children: [
              SizedBox(
                height: 390,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Art(f.backdrop, wide: true),
                    const DecoratedBox(decoration: fade),
                    Positioned(
                      bottom: 0,
                      left: 20,
                      right: 20,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SizedBox(
                            width: 96,
                            height: 145,
                            child: Hero(
                              tag: widget.tag,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Art(f.poster),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.label.toUpperCase(), style: eyebrow),
                                const SizedBox(height: 5),
                                Text(
                                  f.name,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: headline.copyWith(
                                    fontSize: 26,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  [
                                    '★ ${f.score}',
                                    f.year,
                                    if (f.minutes > 0)
                                      '${duration(f.minutes)}${f.tv ? ' / ep' : ''}',
                                  ].where((v) => v.isNotEmpty).join('   ·   '),
                                  style: const TextStyle(
                                    color: gold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: side,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 18),
                    if (f.genres.isNotEmpty)
                      Text(
                        f.genres.join('   /   '),
                        style: const TextStyle(color: muted),
                      ),
                    if (s.hasError)
                      Notice(failure(s.error), retry: () => setState(reload)),
                    if (s.connectionState == ConnectionState.waiting)
                      const SizedBox(
                        height: 52,
                        width: double.infinity,
                        child: Shimmer(),
                      ),
                    const SizedBox(height: 16),
                    if (videos.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (int i = 0; i < videos.take(3).length; i++)
                            ActionPill(
                              i == 0 ? 'Trailer' : 'Trailer ${i + 1}',
                              () => trailer(videos.elementAt(i)['key']),
                              active: i == 0,
                              icon: Icons.play_arrow,
                            ),
                        ],
                      ),
                    const Heading('Synopsis'),
                    Text(
                      (f.data['overview'] ?? '').isEmpty
                          ? 'No synopsis available.'
                          : f.data['overview'],
                      style: const TextStyle(
                        height: 1.55,
                        color: Color(0xffcdccd1),
                      ),
                    ),
                    if (ready) Tracking(f, entry ?? Entry(f)),
                    if (cast.isNotEmpty) const Heading('Cast'),
                  ],
                ),
              ),
              if (cast.isNotEmpty)
                SizedBox(
                  height: 145,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: side,
                    itemCount: cast.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => SizedBox(
                      width: 90,
                      child: Column(
                        children: [
                          SizedBox.square(
                            dimension: 75,
                            child: ClipOval(
                              child: Art(cast[i]['profile_path']),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            cast[i]['name'],
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            cast[i]['character'] ?? '',
                            style: const TextStyle(color: muted, fontSize: 11),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (related.isNotEmpty) Rail('You might also like', related),
            ],
          );
        },
      ),
    );
  }
}

class Tracking extends StatelessWidget {
  final Film f;
  final Entry entry;
  const Tracking(this.f, this.entry, {super.key});
  @override
  Widget build(BuildContext context) {
    final vault = context.watch<Vault>();
    if (vault.failed) {
      return Notice('Library unavailable', retry: vault.load);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading('My library'),
        Wrap(
          spacing: 8,
          runSpacing: 9,
          children: [
            for (final pair in [
              (Status.watchlist, 'Watchlist'),
              (Status.watching, 'Watching'),
              (Status.completed, 'Completed'),
            ])
              ActionPill(
                pair.$2,
                () => edit(
                  context,
                  f,
                  (e) =>
                      e.setStatus(e.status == pair.$1 ? Status.none : pair.$1),
                ),
                active: entry.status == pair.$1,
                icon: entry.status == pair.$1 ? Icons.check : Icons.add,
              ),
            ActionPill(
              'Favourite',
              () => edit(context, f, (e) => e.favourite = !e.favourite),
              active: entry.favourite,
              icon: entry.favourite ? Icons.favorite : Icons.favorite_outline,
            ),
          ],
        ),
        const Heading('Your rating'),
        Row(
          children: [
            for (int i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i stars',
                onPressed: () =>
                    edit(context, f, (e) => e.rating = e.rating == i ? 0 : i),
                icon: Icon(
                  i <= entry.rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: gold,
                  size: 30,
                ),
              ),
          ],
        ),
        if (f.tv && f.seasons.isNotEmpty) ...[
          const Heading('Episodes'),
          for (final season in f.seasons) seasonRow(context, season),
        ],
        if (!entry.empty)
          TextButton(
            onPressed: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Remove from library?'),
                  content: const Text(
                    'This clears your rating, favourites and watch history for this title.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              );
              if (yes == true && context.mounted) {
                edit(context, f, (e) {
                  e.setStatus(Status.none);
                  e.favourite = false;
                  e.rating = 0;
                  e.episodes.clear();
                });
              }
            },
            child: const Text('Remove from library'),
          ),
      ],
    );
  }

  Widget seasonRow(BuildContext context, Json season) {
    final n = season['season_number'];
    final int count = season['episode_count'];
    final complete = entry.status == Status.completed;
    final watched = complete
        ? count
        : entry.episodes.keys.where((key) => key.startsWith('$n/')).length;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('Season $n'),
      subtitle: Text('$watched / $count watched'),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 8,
          children: [
            for (int i = 1; i <= count; i++)
              ActionPill(
                'E$i',
                () => edit(context, f, (e) {
                  if (complete) {
                    for (final s in f.seasons) {
                      for (int j = 1; j <= s['episode_count']; j++) {
                        e.episodes.putIfAbsent(
                          '${s['season_number']}/$j',
                          () => e.finished!,
                        );
                      }
                    }
                  }
                  final key = '$n/$i';
                  if (e.episodes.remove(key) == null) {
                    e.episodes[key] = DateTime.now();
                  }
                  e.setStatus(
                    e.episodes.length == f.data['number_of_episodes']
                        ? Status.completed
                        : Status.watching,
                  );
                }),
                active: complete || entry.episodes.containsKey('$n/$i'),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
