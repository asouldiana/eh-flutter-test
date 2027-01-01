import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/gallery.dart';
import '../services/eh_api.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/state_views.dart';

enum HomeMode { hot('热门漫画'), ranking('排名'), latest('最新'), recommend('推荐');
  const HomeMode(this.label); final String label; }
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.initialMode = HomeMode.hot});
  final HomeMode initialMode;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Gallery> _galleries = [];
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;
  int _page = 0;
  late HomeMode _mode = widget.initialMode;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 0;
    });
    try {
      final result = await _fetch(0);
      if (!mounted) return;
      setState(() => _galleries = result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<List<Gallery>> _fetch(int page) => switch (_mode) {
        HomeMode.hot => EhApi.instance.fetchGalleries(page: page, path: '/popular'),
        HomeMode.ranking => EhApi.instance.fetchGalleries(page: page, path: '/toplist.php'),
        HomeMode.latest => EhApi.instance.fetchGalleries(page: page),
        HomeMode.recommend => EhApi.instance.fetchGalleries(page: page, query: 'language:chinese'),
      };
  Future<void> _loadMore() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await _fetch(_page + 1);
      if (!mounted) return;
      setState(() {
        _page++;
        final ids = _galleries.map((g) => g.id).toSet();
        _galleries.addAll(result.where((g) => !ids.contains(g.id)));
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(28, 18, 16, 8), child: Row(children: [
          PopupMenuButton<HomeMode>(
            initialValue: _mode,
            onSelected: (m) { setState(() => _mode = m); _load(); },
            itemBuilder: (_) => [for (final m in HomeMode.values) PopupMenuItem(value: m, child: Text(m.label))],
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(_mode.label, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFF111827))),
              const Icon(Icons.keyboard_arrow_down, size: 28),
            ]),
          ),
          const Spacer(),
          IconButton(tooltip: '历史', onPressed: _load, icon: const Icon(Icons.history)),
          IconButton(tooltip: '关闭', onPressed: () => SystemNavigator.pop(), icon: const Icon(Icons.close)),
        ])),
        Expanded(child: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _galleries.isEmpty
                  ? const EmptyView(message: '没有解析到画廊，请检查网络或 Cookie')
                  : Column(
                      children: [
                        Expanded(child: GalleryGrid(galleries: _galleries)),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: FilledButton.tonal(
                            onPressed: _loadingMore ? null : _loadMore,
                            child: Text(_loadingMore ? '加载中…' : '加载下一页'),
                          ),
                        ),
                      ],
                    ),
        ),
      ])),
    );
  }
}
