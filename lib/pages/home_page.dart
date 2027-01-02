import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/gallery.dart';
import '../services/eh_api.dart';
import '../sources/source.dart';
import '../sources/source_registry.dart';
import 'history_page.dart';
import 'reader_page.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/state_views.dart';

enum HomeMode { hot('热门漫画'), ranking('排名'), latest('最新'), recommend('推荐');
  const HomeMode(this.label); final String label; }
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.initialMode = HomeMode.hot, this.onSearch});
  final HomeMode initialMode;

  /// Phone header search icon (desktop uses the left rail instead).
  final VoidCallback? onSearch;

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
  // Top-left big title switches the content source (EH/禁漫/picACG);
  // 热门/排名/最新/推荐 is the secondary switch below it.
  MangaSource _source = SourceRegistry.all.first;
  final _scroll = ScrollController();
  bool _showTop = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final show = _scroll.hasClients && _scroll.offset > 400;
      if (show != _showTop) setState(() => _showTop = show);
    });
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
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

  Future<List<Gallery>> _fetch(int page) {
    if (_source.id != 'eh') {
      return _source.browse(
        BrowseMode.values[_mode.index],
        page: page + 1,
      );
    }
    return switch (_mode) {
      HomeMode.hot => EhApi.instance.fetchGalleries(page: page, path: '/popular'),
      HomeMode.ranking => EhApi.instance.fetchGalleries(page: page, path: '/toplist.php'),
      HomeMode.latest => EhApi.instance.fetchGalleries(page: page),
      HomeMode.recommend => EhApi.instance.fetchGalleries(page: page, query: 'language:chinese'),
    };
  }

  Future<void> _openSource(Gallery gallery) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final images = await _source.pageImages(gallery);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (images.isEmpty) throw SourceException('没有拿到页图');
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
            title: gallery.title, pageUrls: images, directImages: true, gallery: gallery),
      ));
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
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
    final phone = MediaQuery.sizeOf(context).width < 600;
    final titleColor = Theme.of(context).colorScheme.onSurface;
    final sourceMenu = PopupMenuButton<MangaSource>(
      initialValue: _source,
      onSelected: (src) { setState(() => _source = src); _load(); },
      itemBuilder: (_) => [for (final src in SourceRegistry.all) PopupMenuItem(value: src, child: Text(src.name))],
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(_source.name, style: TextStyle(fontSize: phone ? 34 : 30, fontWeight: FontWeight.w800, color: titleColor)),
        Icon(Icons.keyboard_arrow_down, size: phone ? 30 : 28, color: titleColor),
      ]),
    );
    final modeChips = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final m in HomeMode.values)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(m.label),
              selected: _mode == m,
              onSelected: (_) { setState(() => _mode = m); _load(); },
            ),
          ),
      ]),
    );
    return Scaffold(
      // Phone Kazumi: rounded back-to-top button, bottom right.
      floatingActionButton: phone && _showTop
          ? FloatingActionButton(
              onPressed: () => _scroll.animateTo(0,
                  duration: const Duration(milliseconds: 350), curve: Curves.easeOut),
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
              foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.arrow_upward),
            )
          : null,
      body: SafeArea(child: Column(children: [
        if (phone) ...[
          // Search + history at top right, big title below left.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              IconButton(tooltip: '搜索', onPressed: widget.onSearch, icon: const Icon(Icons.search, size: 27)),
              IconButton(tooltip: '历史', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryPage())), icon: const Icon(Icons.history, size: 27)),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Align(alignment: Alignment.centerLeft, child: sourceMenu)),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: modeChips),
        ] else
          Padding(padding: const EdgeInsets.fromLTRB(28, 18, 16, 8), child: Row(children: [
            sourceMenu,
            const SizedBox(width: 20),
            Expanded(child: modeChips),
            IconButton(tooltip: '历史', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryPage())), icon: const Icon(Icons.history)),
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
                        Expanded(child: GalleryGrid(galleries: _galleries, controller: _scroll, onTapGallery: _source.id == 'eh' ? null : _openSource)),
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
