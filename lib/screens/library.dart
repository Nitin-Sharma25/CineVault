import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';

import '../providers/vault.dart';
import '../models/title.dart';
import '../widgets/ui.dart';

class Library extends StatefulWidget {
  const Library({super.key});
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  int filter = 0;
  @override
  Widget build(BuildContext context) {
    final vault = context.watch<Vault>();
    final items = vault.entries.values
        .toList()
        .reversed
        .where(
          (e) => switch (filter) {
            1 => e.status == Status.watchlist,
            2 => e.favourite,
            3 => e.status == Status.watching,
            4 => e.status == Status.completed,
            5 => e.rating > 0,
            _ => true,
          },
        )
        .map((e) => e.film)
        .toList();
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 26, 20, 18),
                  child: Text('My library', style: headline),
                ),
                ChoiceStrip(
                  const [
                    'All',
                    'Watchlist',
                    'Favourites',
                    'Watching',
                    'Completed',
                    'Rated',
                  ],
                  filter,
                  (i) => setState(() => filter = i),
                ),
                const SizedBox(height: 22),
              ],
            ),
          ),
          if (vault.loading)
            const SliverToBoxAdapter(
              child: SizedBox(height: 150, child: Shimmer()),
            )
          else if (vault.failed)
            SliverToBoxAdapter(
              child: Notice(
                'Couldn’t open the local library.',
                retry: vault.load,
              ),
            )
          else if (items.isEmpty)
            const SliverToBoxAdapter(
              child: Notice(
                'Nothing here yet. Open a title to start tracking.',
              ),
            )
          else
            FilmGrid(items),
          const SliverToBoxAdapter(child: SizedBox(height: 130)),
        ],
      ),
    );
  }
}

class Stats extends StatelessWidget {
  const Stats({super.key});
  @override
  Widget build(BuildContext context) {
    final vault = context.watch<Vault>();
    if (vault.failed) {
      return Notice('Library unavailable', retry: vault.load);
    }
    final now = DateTime.now();
    final months = List.generate(
      6,
      (i) => DateTime(now.year, now.month - 5 + i),
    );
    final counts = List.filled(6, 0);
    final genres = <String, int>{};
    int minutes = 0, units = 0;
    for (final entry in vault.entries.values) {
      final dates = entry.activity.toList();
      if (dates.isEmpty) {
        continue;
      }
      units += dates.length;
      minutes += dates.length * entry.film.minutes;
      for (final g in entry.film.genres) {
        genres[g] = (genres[g] ?? 0) + 1;
      }
      for (final d in dates) {
        final i = 5 - (now.year - d.year) * 12 - now.month + d.month;
        if (i >= 0 && i < 6) {
          counts[i]++;
        }
      }
    }
    final top = genres.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    const labels = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 140),
        children: [
          const Text('Statistics', style: headline),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: gold.withValues(alpha: .25)),
              gradient: const LinearGradient(
                colors: [Color(0xff342917), panel],
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('WATCH TIME', style: eyebrow),
                const SizedBox(height: 10),
                Text(duration(minutes), style: headline.copyWith(fontSize: 40)),
                Text(
                  '$units movies & episodes  ·  Estimated',
                  style: const TextStyle(color: muted),
                ),
              ],
            ),
          ),
          if (units == 0)
            const Notice(
              'Complete a movie or mark an episode watched to see your activity.',
            )
          else ...[
            const Heading('Monthly activity'),
            SizedBox(
              height: 145,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: counts.reduce((a, b) => a > b ? a : b) + 1.0,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  barGroups: [
                    for (int i = 0; i < 6; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: counts[i].toDouble(),
                            width: 22,
                            color: i == 5 ? gold : const Color(0xff876c39),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                for (int i = 0; i < 6; i++)
                  Expanded(
                    child: Text(
                      '${labels[months[i].month - 1]}\n${counts[i]}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(height: 1.6, color: muted),
                    ),
                  ),
              ],
            ),
            const Heading('Favourite genres'),
            if (top.isEmpty) const Text('No genre information available.'),
            for (final genre in top.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(genre.key),
                        const Spacer(),
                        Text(
                          '${genre.value}',
                          style: const TextStyle(color: gold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: genre.value / top.first.value,
                      backgroundColor: panel,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
