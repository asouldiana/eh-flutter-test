import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_config.dart';
import 'pages/favorites_page.dart';
import 'pages/home_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'pages/sources_page.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'widgets/mobile_bottom_nav.dart';
import 'widgets/side_nav.dart';

class EhKazumiApp extends StatelessWidget {
  const EhKazumiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: StorageService.instance.themeModeNotifier,
      builder: (context, mode, _) => MaterialApp(
        title: kAppTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        home: const _Shell(),
      ),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;
  bool _ready = false;

  // Extension sources ship on Android first; Windows keeps its 4 tabs
  // until adapted later.
  static bool get _showSources =>
      defaultTargetPlatform == TargetPlatform.android;

  List<Widget> get _pages => [
        HomePage(onSearch: () => _select(1)),
        const SearchPage(),
        HomePage(initialMode: HomeMode.ranking, onSearch: () => _select(1)),
        const FavoritesPage(),
        if (_showSources) const SourcesPage(),
        const SettingsPage(),
      ];

  int get _settingsPage => _showSources ? 5 : 4;

  // Phone bottom bar 推荐/排名/收藏/我的 -> shell pages.
  List<int> get _bottomPages => [0, 2, 3, _settingsPage];

  @override
  void initState() {
    super.initState();
    StorageService.instance.init().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  void _select(int value) => setState(() => _index = value);

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    // Android back button: from a non-home tab, go back to Home first
    // instead of exiting the app. Pushed routes (detail / reader) sit
    // above this shell, so back there pops them normally.
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) _select(0);
      },
      child: LayoutBuilder(builder: (context, constraints) {
        // Phone (<600px): Kazumi mobile bottom bar; desktop left rail.
        // Light/dark follows the Settings choice (default light).
        if (constraints.maxWidth < 600) {
          final bottom = _bottomPages.indexOf(_index);
          return Scaffold(
            body: IndexedStack(index: _index, children: _pages),
            bottomNavigationBar: MobileBottomNav(
              index: bottom < 0 ? 0 : bottom,
              onChanged: (i) => _select(_bottomPages[i]),
            ),
          );
        }
        return Scaffold(
          body: Row(children: [
            SideNav(index: _index, onChanged: _select, onSearch: () => _select(1), showSources: _showSources),
            Expanded(child: IndexedStack(index: _index, children: _pages)),
          ]),
        );
      }),
    );
  }
}
