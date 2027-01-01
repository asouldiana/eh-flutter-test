import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../services/favorites_service.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/state_views.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('本地收藏'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _galleries.isEmpty
              ? const EmptyView(message: '还没有收藏，在详情页点爱心添加')
              : GalleryGrid(galleries: _galleries),
    );
  }
}
