import 'package:flutter/material.dart';

import '../services/favorites_service.dart';
import '../services/source_storage.dart';
import '../sources/source.dart';
import '../sources/source_registry.dart';
import 'source_browse_page.dart';
import 'source_login_page.dart';

/// Extension source management: enable/disable, API domain, login state,
/// account-favorite sync. One source = one manga site.
class SourcesPage extends StatefulWidget {
  const SourcesPage({super.key});

  @override
  State<SourcesPage> createState() => _SourcesPageState();
}

class _SourcesPageState extends State<SourcesPage> {
  final _storage = SourceStorage.instance;
  int _tick = 0; // bump to reload async states

  void _refresh() => setState(() => _tick++);

  Future<void> _editDomain(MangaSource source) async {
    final controller = TextEditingController(text: await source.baseUrl());
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${source.name} API 域名'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'https://...'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消')),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('保存')),
        ],
      ),
    );
    if (ok == true) {
      await source.setBaseUrl(controller.text);
      _refresh();
    }
    controller.dispose();
  }

  Future<void> _syncFavorites(MangaSource source) async {
    try {
      final account = await source.accountFavorites();
      final added =
          await FavoritesService.instance.mergeAccountFavorites(account);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('已合并账号收藏：新增 $added 条，本地收藏全部保留')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('扩展源')),
      body: ListView(
        key: ValueKey(_tick),
        padding: const EdgeInsets.all(16),
        children: [
          const Text('一个源对应一个漫画站。登录后账号收藏会与本地收藏合并，本地记录不会丢。'),
          const SizedBox(height: 12),
          for (final source in SourceRegistry.all) _sourceCard(source),
        ],
      ),
    );
  }

  Widget _sourceCard(MangaSource source) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(source.name,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                ),
                FutureBuilder<bool>(
                  future: _storage.enabled(source.id),
                  builder: (_, snap) => Switch(
                    value: snap.data ?? true,
                    onChanged: (v) async {
                      await _storage.setEnabled(source.id, v);
                      _refresh();
                    },
                  ),
                ),
              ],
            ),
            Text(source.description),
            const SizedBox(height: 6),
            FutureBuilder<String>(
              future: source.baseUrl(),
              builder: (_, snap) => Text('API：${snap.data ?? ''}',
                  style: const TextStyle(fontSize: 12)),
            ),
            FutureBuilder<bool>(
              future: source.isLoggedIn,
              builder: (_, snap) => Text(
                (snap.data ?? false) ? '已登录' : (source.supportsLogin ? '未登录（可先本地收藏，登录后再合并）' : '未填 Cookie（设置里填）'),
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => SourceBrowsePage(source: source))),
                  child: const Text('浏览 / 搜索'),
                ),
                if (source.supportsLogin)
                  OutlinedButton(
                  onPressed: () async {
                    final ok = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                            builder: (_) =>
                                SourceLoginPage(source: source)));
                    if (ok == true) _refresh();
                  },
                  child: const Text('登录'),
                ),
                if (source.supportsLogin)
                  OutlinedButton(
                  onPressed: () => _syncFavorites(source),
                  child: const Text('合并账号收藏'),
                ),
                if (source.supportsLogin)
                  OutlinedButton(
                  onPressed: () => _editDomain(source),
                  child: const Text('改域名'),
                ),
                if (source.supportsLogin)
                  TextButton(
                  onPressed: () async {
                    await source.logout();
                    _refresh();
                  },
                  child: const Text('退出登录'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
