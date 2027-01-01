import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../services/eh_api.dart';
import '../services/tag_translation_service.dart';
import '../widgets/gallery_grid.dart';
import '../widgets/state_views.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  List<Gallery> _results = [];
  String? _error;
  bool _loading = false;
  bool _searched = false;
  String _category = '全部';

  // f_cats excludes categories by bit; 0 shows everything. These presets
  // keep only the named category by excluding all others (1023 = all bits).
  static const _categories = <String, int>{
    '全部': 0,
    'Doujinshi': 1023 - 2,
    'Manga': 1023 - 4,
    'Artist CG': 1023 - 8,
    'Game CG': 1023 - 16,
    'Western': 1023 - 512,
    'Non-H': 1023 - 256,
    'Image Set': 1023 - 32,
    'Cosplay': 1023 - 64,
    'Asian Porn': 1023 - 128,
    'Misc': 1023 - 1,
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
      _searched = true;
    });
    try {
      await TagTranslationService.instance.ensureLoaded();
      final result = await EhApi.instance.fetchGalleries(
        // Chinese tag names map back to EH syntax, e.g. 巨乳 -> female:"big breasts$"
        query: TagTranslationService.instance
            .translateQuery(_controller.text.trim()),
        categoryBits: _categories[_category] ?? 0,
      );
      if (!mounted) return;
      setState(() => _results = result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('搜索')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: '关键词 / 中文标签，如 巨乳、language:chinese',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(onPressed: _search, child: const Text('搜索')),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: _categories.keys.map((name) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(name),
                    selected: _category == name,
                    onSelected: (_) {
                      setState(() => _category = name);
                      if (_searched) _search();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _search)
                    : !_searched
                        ? const EmptyView(message: '输入关键词开始搜索')
                        : _results.isEmpty
                            ? const EmptyView(message: '没有结果')
                            : GalleryGrid(galleries: _results),
          ),
        ],
      ),
    );
  }
}
