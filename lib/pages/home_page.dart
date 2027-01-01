import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../services/eh_api.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/state_views.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Gallery> _galleries = [];
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;
  int _page = 0;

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
      final result = await EhApi.instance.fetchGalleries(page: 0);
      if (!mounted) return;
      setState(() => _galleries = result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await EhApi.instance.fetchGalleries(page: _page + 1);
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
      appBar: AppBar(
        title: const Text('首页'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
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
    );
  }
}
