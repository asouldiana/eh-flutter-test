import 'package:flutter/material.dart';

import '../services/history_service.dart';
import '../sources/source_registry.dart';
import 'reader_page.dart';

/// Reading history with progress; tap to continue where you left off.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<HistoryEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    HistoryService.instance.list().then((v) {
      if (mounted) {
        setState(() {
          _entries = v;
          _loading = false;
        });
      }
    });
  }

  Future<void> _continue(HistoryEntry e) async {
    final source = SourceRegistry.byId(e.gallery.sourceId);
    if (source == null || e.gallery.sourceId == 'eh') return;
    showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      final images = await source.pageImages(e.gallery);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (images.isEmpty) throw Exception('没有拿到页图');
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ReaderPage(
                title: e.gallery.title,
                pageUrls: images,
                directImages: true,
                gallery: e.gallery,
                initialPage: e.page.clamp(0, images.length - 1),
              )));
    } catch (err) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('历史'), actions: [
        if (_entries.isNotEmpty)
          IconButton(
              tooltip: '清空',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                await HistoryService.instance.clear();
                if (mounted) setState(() => _entries = []);
              }),
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? const Center(child: Text('还没有阅读记录'))
              : ListView.builder(
                  itemCount: _entries.length,
                  itemBuilder: (_, i) {
                    final e = _entries[i];
                    return ListTile(
                      leading: e.gallery.coverUrl.isEmpty
                          ? const Icon(Icons.menu_book)
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(e.gallery.coverUrl,
                                  width: 44,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.menu_book))),
                      title: Text(e.gallery.title,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(e.total > 0
                          ? '读到第 ${e.page + 1} / ${e.total} 页'
                          : '已打开'),
                      onTap: () => _continue(e),
                    );
                  },
                ),
    );
  }
}
