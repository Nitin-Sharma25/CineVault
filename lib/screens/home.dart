import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../models/title.dart';
import '../providers/vault.dart';
import '../services/catalog.dart';
import '../widgets/ui.dart';

class Home extends StatefulWidget {
  final VoidCallback search;
  const Home(this.search, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late Map<String, Future<List<Film>>> feeds;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    final api = context.read<Catalog>();
    feeds = shelves.map((name, path) => MapEntry(name, api.shelf(path)));
  }

  @override
  Widget build(BuildContext context) {
    final preview = context.read<Catalog>().preview;
    return RefreshIndicator(
      onRefresh: () async {
        setState(reload);
        await Future.wait(
          feeds.values.map((f) => f.catchError((_) => <Film>[])),
        );
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            Stack(
              children: [
                FutureBuilder(
                  future: feeds.values.first,
                  builder: (_, s) => s.hasData && s.data!.isNotEmpty
                      ? Spotlight(s.data!.take(5).toList())
                      : SizedBox(
                          height: 380,
                          child: s.connectionState == ConnectionState.waiting
                              ? const Shimmer()
                              : Notice(
                                  s.hasError
                                      ? failure(s.error)
                                      : 'No featured titles today',
                                  retry: () => setState(reload),
                                ),
                        ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 14, 0),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/brand/header.png',
                          width: 36,
                          height: 36,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(width: 7),
                        const Text(
                          'CINE',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                        const Text(
                          'VAULT',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 1,
                            color: gold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: widget.search,
                          tooltip: 'Search',
                          icon: const Icon(Icons.search_rounded, size: 27),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (preview)
              const Padding(
                padding: side,
                child: Text(
                  'Preview catalogue  ·  Add a TMDB token for live titles',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ),
            for (final e in feeds.entries)
              FutureBuilder(
                future: e.value,
                builder: (_, s) {
                  if (s.hasError) {
                    return e.key == feeds.keys.first
                        ? const SizedBox.shrink()
                        : Notice(
                            '${e.key} · ${failure(s.error)}',
                            retry: () => setState(reload),
                          );
                  }
                  if (!s.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: SizedBox(
                        height: 200,
                        width: double.infinity,
                        child: Shimmer(),
                      ),
                    );
                  }
                  if (s.data!.isEmpty || preview && e.key == 'Upcoming') {
                    return const SizedBox.shrink();
                  }
                  return Rail(
                    preview
                        ? const {
                            'Trending now': 'Spotlight',
                            'Popular movies': 'Movies',
                            'Top rated series': 'Series',
                          }[e.key]!
                        : e.key,
                    s.data!,
                  );
                },
              ),
            const SizedBox(height: 34),
            const Text('CREDITS', style: eyebrow),
            const SizedBox(height: 14),
            SvgPicture.network(
              'https://www.themoviedb.org/assets/2/v4/logos/v2/blue_short-8e7b30f73a4020692ccca9c88bafe5dcb6f8a62a4c6bc55cd9ba82bb2cd95f6c.svg',
              width: 90,
              errorBuilder: (_, _, _) => const Text('TMDB'),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(32, 12, 32, 140),
              child: Text(
                'This product uses the TMDB API but is not endorsed or certified by TMDB.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QuickSave extends StatefulWidget {
  final Film film;
  const QuickSave(this.film, {super.key});
  @override
  State<QuickSave> createState() => _QuickSaveState();
}

class _QuickSaveState extends State<QuickSave> {
  bool busy = false;
  Future<void> save() async {
    final vault = context.read<Vault>();
    final film = widget.film;
    setState(() => busy = true);
    try {
      final full =
          vault.entries[film.key]?.film ??
          await context.read<Catalog>().details(film);
      if (!mounted) {
        return;
      }
      await edit(context, full, (e) {
        if (e.status == Status.none) {
          e.setStatus(Status.watchlist);
        } else if (e.status == Status.watchlist) {
          e.setStatus(Status.none);
        }
      });
    } catch (e) {
      if (mounted) {
        message(context, failure(e));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = context.select<Vault, Status>(
      (v) => v.entries[widget.film.key]?.status ?? Status.none,
    );
    if (status == Status.completed || status == Status.watching) {
      return const SizedBox.shrink();
    }
    final saved = status == Status.watchlist;
    return IconButton.filledTonal(
      tooltip: saved ? 'Remove from watchlist' : 'Add to watchlist',
      style: IconButton.styleFrom(
        backgroundColor: panel,
        foregroundColor: saved ? gold : Colors.white,
      ),
      onPressed: busy ? null : save,
      icon: busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined),
    );
  }
}

class Spotlight extends StatefulWidget {
  final List<Film> items;
  const Spotlight(this.items, {super.key});
  @override
  State<Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends State<Spotlight> {
  int index = 0;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: (MediaQuery.sizeOf(context).height * .62)
        .clamp(465, 690)
        .toDouble(),
    child: Stack(
      children: [
        PageView.builder(
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => index = i),
          itemBuilder: (_, i) {
            final f = widget.items[i];
            final tag = Object();
            return Stack(
              fit: StackFit.expand,
              children: [
                Art(f.backdrop, wide: true),
                const DecoratedBox(decoration: fade),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 50),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('━  FEATURED', style: eyebrow),
                        const SizedBox(height: 9),
                        Text(
                          f.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: headline.copyWith(
                            fontFamily: 'serif',
                            fontSize: 42,
                            height: 1.04,
                            shadows: const [Shadow(blurRadius: 18)],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: gold,
                              size: 18,
                            ),
                            Flexible(
                              child: Text(
                                ' ${[f.score, f.year, f.label].where((s) => s.isNotEmpty).join(' · ')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 19),
                        Row(
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: ActionPill(
                                  'View details',
                                  () => showFilm(context, f, tag),
                                  icon: Icons.play_arrow_rounded,
                                  active: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            QuickSave(f, key: ValueKey(f.key)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        Positioned(
          bottom: 18,
          left: 22,
          child: Row(
            children: [
              for (int i = 0; i < widget.items.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.only(right: 5),
                  height: 4,
                  width: index == i ? 25 : 6,
                  decoration: BoxDecoration(
                    color: index == i ? gold : Colors.white30,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
