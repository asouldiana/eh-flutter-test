import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../models/gallery_detail.dart';
import '../services/eh_api.dart';
import '../services/favorites_service.dart';
import '../services/storage_service.dart';
import '../services/tag_translation_service.dart';
import '../widgets/state_views.dart';
import 'reader_page.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.gallery});

  final Gallery gallery;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  GalleryDetail? _detail;
  String? _error;
  bool _favorite = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      // Load EH tag Chinese translation (cached; EhTagTranslation db).
      await TagTranslationService.instance.ensureLoaded();
      final detail = await EhApi.instance.fetchDetail(widget.gallery);
      final favorite =
          await FavoritesService.instance.isFavorite(widget.gallery.id);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _favorite = favorite;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _toggleFavorite() async {
    final gallery = _detail?.gallery ?? widget.gallery;
    final now = await FavoritesService.instance.toggle(gallery);
    if (!mounted) return;
    setState(() => _favorite = now);
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          detail?.gallery.title ?? widget.gallery.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: _toggleFavorite,
            icon: Icon(_favorite ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : detail == null
              ? const LoadingView()
              : _buildBody(detail),
    );
  }

  Widget _buildBody(GalleryDetail detail) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 1100;
        final header = _header(detail);
        final thumbs = _thumbs(detail);
        if (!wide) {
          return ListView(children: [header, thumbs]);
        }
        // Kazumi-style wide layout: info column + thumbnail wall.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 420,
              child: SingleChildScrollView(child: header),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: SingleChildScrollView(child: thumbs)),
          ],
        );
      },
    );
  }

  Widget _header(GalleryDetail detail) {
    final gallery = detail.gallery;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (gallery.coverUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                gallery.coverUrl,
                headers: {
                  if (StorageService.instance.cookie.isNotEmpty)
                    'Cookie': StorageService.instance.cookie,
                },
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            gallery.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            [
              if (gallery.category.isNotEmpty) gallery.category,
              if (gallery.pages > 0) '${gallery.pages} 页',
              if (detail.language.isNotEmpty) detail.language,
              if (detail.fileSize.isNotEmpty) detail.fileSize,
            ].join(' · '),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: detail.pageUrls.isEmpty
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReaderPage(
                          title: gallery.title,
                          pageUrls: detail.pageUrls,
                        ),
                      ),
                    ),
            icon: const Icon(Icons.menu_book),
            label: const Text('开始阅读'),
          ),
          const SizedBox(height: 20),
          for (final entry in detail.tagGroups.entries) ...[
            Text(TagTranslationService.instance.namespaceName(entry.key),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: entry.value
                  .map((tag) => Chip(label: Text(TagTranslationService.instance.translate(entry.key, tag))))
                  .toList(),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _thumbs(GalleryDetail detail) {
    if (detail.thumbUrls.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text('未解析到缩略图'),
      );
    }
    final phone = MediaQuery.sizeOf(context).width < 600;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(phone ? 12 : 20),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        // ~3 columns on phones, roomier wall on desktop.
        maxCrossAxisExtent: phone ? 130 : 180,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: detail.thumbUrls.length,
      itemBuilder: (context, index) {
        return InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ReaderPage(
                title: detail.gallery.title,
                pageUrls: detail.pageUrls,
                initialPage: index,
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              detail.thumbUrls[index],
              fit: BoxFit.cover,
              headers: {
                if (StorageService.instance.cookie.isNotEmpty)
                  'Cookie': StorageService.instance.cookie,
              },
              errorBuilder: (_, __, ___) =>
                  const Center(child: Icon(Icons.broken_image)),
            ),
          ),
        );
      },
    );
  }
}
