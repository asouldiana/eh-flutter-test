import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../services/favorites_service.dart';
import '../widgets/gallery_grid.dart';
import '../sources/source_registry.dart';
import '../widgets/state_views.dart';
import 'detail_page.dart';
import 'reader_page.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Gallery> _galleries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await FavoritesService.instance.load();
    if (!mounted) return;
    setState(() {
      _galleries = result;
      _loading = false;
    });
  }

  Future<void> _open(Gallery gallery) async {
    if (gallery.sourceId == 'eh') {
      await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DetailPage(gallery: gallery)));
      return;
    }
    final source = SourceRegistry.byId(gallery.sourceId);
    if (source == null) return;
    try {
      final images = await source.pageImages(gallery);
      if (!mounted || images.isEmpty) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
          title: gallery.title,
          pageUrls: images,
          directImages: true,
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('收藏（本地+账号合并）'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _galleries.isEmpty
              ? const EmptyView(message: '还没有收藏，在详情页点爱心添加')
              : GalleryGrid(
                  galleries: _galleries,
                  onTapGallery: _open,
                ),
    );
  }
}
