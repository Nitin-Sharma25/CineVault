import 'package:material_ui/material_ui.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';

import '../models/title.dart';
import '../providers/vault.dart';
import '../screens/details.dart';

const ink = Color(0xff09090b),
    gold = Color(0xffe5b85c),
    panel = Color(0xff1a1a1e),
    muted = Color(0xffaaa8b0);
const side = EdgeInsets.symmetric(horizontal: 20);
const headline = TextStyle(
  fontSize: 31,
  fontWeight: FontWeight.w700,
  letterSpacing: -1.2,
);
const eyebrow = TextStyle(
  color: gold,
  fontSize: 11,
  fontWeight: FontWeight.w700,
  letterSpacing: 2,
);
const fade = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xb509090b),
      Colors.transparent,
      Color(0x2409090b),
      Color(0xde09090b),
      ink,
    ],
    stops: [0, .28, .43, .83, 1],
  ),
);
void message(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );
Future<void> edit(
  BuildContext context,
  Film film,
  void Function(Entry) change,
) async {
  final ok = await context.read<Vault>().change(film, change);
  if (!ok && context.mounted) {
    message(context, 'Couldn’t save. Check your library and try again.');
  }
}

class Shimmer extends StatefulWidget {
  const Shimmer({super.key});
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();
  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final x = animation.value * 4 - 2;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(x - 1, 0),
            end: Alignment(x + 1, .3),
            colors: const [panel, Color(0xff303036), panel],
          ),
        ),
      );
    },
  );
}

class Art extends StatelessWidget {
  final String? path;
  final bool wide;
  const Art(this.path, {this.wide = false, super.key});
  @override
  Widget build(BuildContext context) {
    const fallback = ColoredBox(
      color: panel,
      child: Center(child: Icon(Icons.movie_outlined, color: muted)),
    );
    if (path == null) {
      return fallback;
    }
    return CachedNetworkImage(
      imageUrl: 'https://image.tmdb.org/t/p/${wide ? 'w1280' : 'w342'}$path',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, _) => const Shimmer(),
      errorWidget: (_, _, _) => fallback,
    );
  }
}

class ActionPill extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool active;
  final IconData? icon;
  const ActionPill(
    this.text,
    this.onTap, {
    this.active = false,
    this.icon,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final color = active ? ink : Colors.white;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: active ? gold : panel.withValues(alpha: .93),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: active ? gold : Colors.white12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 7),
              ],
              Text(
                text,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Notice extends StatelessWidget {
  final String text;
  final VoidCallback? retry;
  const Notice(this.text, {this.retry, super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            retry == null
                ? Icons.local_movies_outlined
                : Icons.cloud_off_outlined,
            color: gold,
            size: 30,
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.5),
          ),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

void showFilm(BuildContext context, Film film, Object tag) => Navigator.push(
  context,
  PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (_, _, _) => Details(film, tag),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  ),
);

class Poster extends StatefulWidget {
  final Film film;
  const Poster(this.film, {super.key});
  @override
  State<Poster> createState() => _PosterState();
}

class _PosterState extends State<Poster> {
  final tag = Object();
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final film = widget.film;
    final saved = context.select<Vault, Entry?>((v) => v.entries[film.key]);
    final int total = saved?.film.data['number_of_episodes'] ?? 0;
    return GestureDetector(
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: () => showFilm(context, film, tag),
      child: AnimatedScale(
        scale: down ? .95 : 1,
        duration: const Duration(milliseconds: 150),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: tag,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Art(film.poster),
                    ),
                  ),
                  if (saved != null &&
                      (saved.favourite || saved.status != Status.none))
                    Positioned(
                      top: 8,
                      left: 7,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black87,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            saved.favourite
                                ? Icons.favorite_rounded
                                : switch (saved.status) {
                                    Status.completed => Icons.check_rounded,
                                    Status.watching => Icons.play_arrow_rounded,
                                    _ => Icons.bookmark_rounded,
                                  },
                            size: 15,
                            color: gold,
                          ),
                        ),
                      ),
                    ),
                  if (total > 0 &&
                      saved != null &&
                      saved.status == Status.watching)
                    Positioned(
                      bottom: 9,
                      left: 10,
                      right: 10,
                      child: LinearProgressIndicator(
                        value: (saved.episodes.length / total).clamp(0.0, 1.0),
                        backgroundColor: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: gold, size: 14),
                          Text(
                            ' ${film.score}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Text(
              film.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            Text(
              [film.label, film.year].where((s) => s.isNotEmpty).join('  ·  '),
              maxLines: 1,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  final String title;
  const Heading(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 14),
    child: Text(
      title,
      style: headline.copyWith(fontSize: 21, letterSpacing: -.5),
    ),
  );
}

class Rail extends StatelessWidget {
  final String title;
  final List<Film> items;
  const Rail(this.title, this.items, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(padding: side, child: Heading(title)),
      SizedBox(
        height: 251,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: side,
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) => SizedBox(width: 135, child: Poster(items[i])),
        ),
      ),
    ],
  );
}

class FilmGrid extends StatelessWidget {
  final List<Film> items;
  const FilmGrid(this.items, {super.key});
  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: side,
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 190,
        crossAxisSpacing: 13,
        mainAxisSpacing: 18,
        childAspectRatio: .54,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => Poster(items[i]),
    ),
  );
}

class ChoiceStrip extends StatelessWidget {
  final List<String> values;
  final int index;
  final ValueChanged<int> select;
  const ChoiceStrip(this.values, this.index, this.select, {super.key});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: side,
    child: Row(
      children: [
        for (int i = 0; i < values.length; i++)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionPill(values[i], () => select(i), active: i == index),
          ),
      ],
    ),
  );
}
