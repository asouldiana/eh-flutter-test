import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../services/favorites_service.dart';
import '../sources/source.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/state_views.dart';
import 'reader_page.dart';

/// Search + read within one extension source.
class SourceBrowsePage extends StatefulWidget {
  const SourceBrowsePage({super.key, required this.source});
  final MangaSource source;

  @override
  State<SourceBrowsePage> createState() => _SourceBrowsePageState();
}

class _SourceBrowsePageState extends State<SourceBrowsePage> {
  final _query = TextEditingController();
  List<Gallery> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await widget.source.search(_query.text.trim());
      if (mounted) setState(() => _results = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Gallery gallery) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final images = await widget.source.pageImages(gallery);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (images.isEmpty) throw SourceException('没有拿到页图');
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
          title: gallery.title,
          pageUrls: images,
          directImages: widget.source.id != 'eh',
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _favorite(Gallery gallery) async {
    final now = await FavoritesService.instance.toggle(gallery);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(now ? '已加入本地收藏' : '已取消收藏')));
  }

  @override
  Widget build(BuildContext context) {
    // Same layout / interaction as the built-in Kazumi-style search page:
    // search field + button on top, adaptive card grid below,
    // tap a card to read, long-press to favorite.
    return Scaffold(
      appBar: AppBar(title: Text(widget.source.name)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _query,
                    decoration: InputDecoration(
                      hintText: '在${widget.source.name}里搜索',
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(onPressed: _search, child: const Text('搜索')),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _search)
                    : _results.isEmpty
                        ? const EmptyView(message: '输入关键词开始搜索，长按卡片收藏')
                        : GalleryGrid(
                            galleries: _results,
                            onTapGallery: _open,
                            onLongPressGallery: _favorite,
                          ),
          ),
        ],
      ),
    );
  }
}
