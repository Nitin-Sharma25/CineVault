import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import 'providers/vault.dart';
import 'services/catalog.dart';
import 'services/database.dart';
import 'screens/home.dart';
import 'screens/explore.dart';
import 'screens/library.dart';
import 'widgets/ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: ink,
    ),
  );
  runApp(
    MultiProvider(
      providers: [
        Provider(
          create: (_) => Catalog(http.Client()),
          dispose: (_, api) => api.client.close(),
        ),
        ChangeNotifierProvider(
          create: (_) => Vault(VaultDb())..load(),
          lazy: false,
        ),
      ],
      child: const CineVault(),
    ),
  );
}

class CineVault extends StatelessWidget {
  const CineVault({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'CineVault',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        surface: ink,
        onPrimary: ink,
      ),
      splashFactory: NoSplash.splashFactory,
    ),
    home: const Shell(),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  final visited = {0};
  void select(int i) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      index = i;
      visited.add(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      Home(() => select(1)),
      const Explore(),
      const Library(),
      const Stats(),
    ];
    const tabs = [
      ('Home', Icons.home_filled),
      ('Explore', Icons.search_rounded),
      ('Library', Icons.bookmarks_outlined),
      ('Stats', Icons.bar_chart_rounded),
    ];
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: index,
            children: [
              for (int i = 0; i < 4; i++)
                TickerMode(
                  enabled: i == index,
                  child: visited.contains(i)
                      ? screens[i]
                      : const SizedBox.shrink(),
                ),
            ],
          ),
          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            Positioned(
              bottom: 14,
              left: 16,
              right: 16,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 470),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(34),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          height: 67,
                          decoration: BoxDecoration(
                            color: const Color(0xe218181b),
                            borderRadius: BorderRadius.circular(34),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Row(
                            children: [
                              for (int i = 0; i < 4; i++)
                                Expanded(
                                  child: Semantics(
                                    selected: index == i,
                                    button: true,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => select(i),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          AnimatedScale(
                                            scale: index == i ? 1.12 : 1,
                                            duration: const Duration(
                                              milliseconds: 230,
                                            ),
                                            child: Icon(
                                              tabs[i].$2,
                                              size: 23,
                                              color: index == i ? gold : muted,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            tabs[i].$1,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: index == i ? gold : muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
