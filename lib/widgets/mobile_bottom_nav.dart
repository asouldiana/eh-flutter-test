import 'package:flutter/material.dart';

/// Phone Kazumi bottom bar: 推荐 / 排名 / 收藏 / 我的,
/// selected item in a pale-blue capsule over its label.
class MobileBottomNav extends StatelessWidget {
  const MobileBottomNav({super.key, required this.index, required this.onChanged});

  /// Bottom-bar position 0..3 (not the shell page index).
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const items = <({IconData icon, IconData sel, String label})>[
      (icon: Icons.home_outlined, sel: Icons.home, label: '推荐'),
      (icon: Icons.trending_up, sel: Icons.trending_up, label: '排名'),
      (icon: Icons.favorite_border, sel: Icons.favorite, label: '收藏'),
      (icon: Icons.settings_outlined, sel: Icons.settings, label: '我的'),
    ];
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(i),
                    borderRadius: BorderRadius.circular(20),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 64,
                        height: 34,
                        decoration: BoxDecoration(
                          color: index == i
                              ? scheme.secondaryContainer
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(index == i ? items[i].sel : items[i].icon,
                            size: 24, color: scheme.onSurface),
                      ),
                      const SizedBox(height: 3),
                      Text(items[i].label,
                          style: TextStyle(fontSize: 12, color: scheme.onSurface)),
                    ]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
