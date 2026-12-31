import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/title.dart';
import '../services/catalog.dart';
import '../widgets/ui.dart';

class Explore extends StatefulWidget {
  const Explore({super.key});
  @override
  State<Explore> createState() => _ExploreState();
}

class _ExploreState extends State<Explore> {
  final input = TextEditingController();
  final scroll = ScrollController();
  Timer? timer;
  int type = 0, genre = 0, page = 1, revision = 0;
  bool loading = false, more = true;
  String? error;
  final items = <Film>[];
  @override
  void initState() {
    super.initState();
    fetch();
  }

  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void reset({bool debounce = false}) {
    timer?.cancel();
    revision++;
    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
    setState(() {
      page = 1;
      items.clear();
      loading = true;
      more = true;
      error = null;
    });
    timer = Timer(Duration(milliseconds: debounce ? 400 : 0), fetch);
  }

  Future<void> fetch() async {
    final request = revision;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await context.read<Catalog>().browse(
        type == 0 ? 'movie' : 'tv',
        input.text.trim(),
        filters.values.elementAt(genre),
        page,
      );
      if (!mounted || request != revision) {
        return;
      }
      items.addAll(data.$1);
      more = data.$2;
      page++;
    } catch (e) {
      if (request == revision) {
        error = failure(e);
      }
    }
    if (mounted && request == revision) {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: CustomScrollView(
      controller: scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 26, 20, 18),
                child: Text('Explore', style: headline),
              ),
              Padding(
                padding: side,
                child: TextField(
                  controller: input,
                  onChanged: (_) => reset(debounce: true),
                  decoration: InputDecoration(
                    hintText: 'Search ${type == 0 ? 'movies' : 'TV shows'}',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: input.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              input.clear();
                              reset();
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: panel,
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ChoiceStrip(const ['Movies', 'TV shows'], type, (i) {
                type = i;
                reset();
              }),
              const SizedBox(height: 10),
              ChoiceStrip(filters.keys.toList(), genre, (i) {
                genre = i;
                reset();
              }),
              const SizedBox(height: 22),
            ],
          ),
        ),
        FilmGrid(items),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 125),
            child: Center(
              child: loading
                  ? const SizedBox(width: 180, height: 55, child: Shimmer())
                  : error != null
                  ? Notice(error!, retry: fetch)
                  : Column(
                      children: [
                        if (items.isEmpty)
                          Notice(
                            more
                                ? 'No matches on this page'
                                : 'No matches. Try another title or genre.',
                          ),
                        if (more)
                          ActionPill(
                            'Load more',
                            fetch,
                            icon: Icons.expand_more,
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    ),
  );
}
