import 'package:flutter/material.dart';

import 'pages/favorites_page.dart';
import 'pages/home_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'widgets/side_nav.dart';

class EhKazumiApp extends StatelessWidget {
  const EhKazumiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EH Kazumi Desktop',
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

  static const _pages = [
    HomePage(),
    SearchPage(),
    FavoritesPage(),
    SettingsPage(),
  ];

  @override
  void initState() {
    super.initState();
    StorageService.instance.init().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        // Kazumi-style wide desktop shell: expanded rail on wide windows,
        // compact rail when narrow. Content area always fills the rest.
        final extended = constraints.maxWidth >= 1200;
        return Scaffold(
          body: Row(
            children: [
              SideNav(
                index: _index,
                extended: extended,
                onChanged: (value) => setState(() => _index = value),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: IndexedStack(index: _index, children: _pages),
              ),
            ],
          ),
        );
      },
    );
  }
}
