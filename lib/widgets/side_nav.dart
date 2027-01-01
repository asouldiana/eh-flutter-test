import 'package:flutter/material.dart';

class SideNav extends StatelessWidget {
  const SideNav({
    super.key,
    required this.index,
    required this.onChanged,
    required this.extended,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    return NavigationRail(
      extended: extended,
      selectedIndex: index,
      onDestinationSelected: onChanged,
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: extended
            ? const Text(
                'EH Kazumi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              )
            : const Icon(Icons.auto_stories, size: 28),
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: Text('首页'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.search),
          label: Text('搜索'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.favorite_border),
          selectedIcon: Icon(Icons.favorite),
          label: Text('收藏'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('设置'),
        ),
      ],
    );
  }
}
