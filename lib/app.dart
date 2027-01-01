import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'pages/favorites_page.dart';
import 'pages/home_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'pages/sources_page.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'widgets/side_nav.dart';

class EhKazumiApp extends StatelessWidget {
  const EhKazumiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EH Kazumi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const _Shell(),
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

  static List<Widget> get _pages => [
        const HomePage(),
        const SearchPage(),
        const FavoritesPage(),
        if (_showSources) const SourcesPage(),
        const SettingsPage(),
      ];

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final body = IndexedStack(index: _index, children: _pages);
          // Phone / narrow window: bottom navigation bar (Android style).
          if (width < 600) {
            return Scaffold(
              body: body,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _select,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: '首页',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.search),
                    label: '搜索',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.favorite_border),
                    selectedIcon: Icon(Icons.favorite),
                    label: '收藏',
                  ),
                  if (_showSources)
                    const NavigationDestination(
                      icon: Icon(Icons.extension_outlined),
                      selectedIcon: Icon(Icons.extension),
                      label: '扩展源',
                    ),
                  const NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: '设置',
                  ),
                ],
              ),
            );
          }
          // Kazumi-style wide shell: expanded rail on wide windows,
          // compact rail in between. Content fills the rest.
          return Scaffold(
            body: Row(
              children: [
                SideNav(
                  index: _index,
                  extended: width >= 1200,
                  onChanged: _select,
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          );
        },
      ),
    );
  }
}
