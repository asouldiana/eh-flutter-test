import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../pages/detail_page.dart';
import 'gallery_card.dart';

/// Wide-screen adaptive grid: more columns as the window grows, like Kazumi.
class GalleryGrid extends StatelessWidget {
  const GalleryGrid({super.key, required this.galleries});

  final List<Gallery> galleries;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxExtent = width > 1600
            ? 230.0
            : width > 1100
                ? 250.0
                : 280.0;
        return GridView.builder(
          padding: const EdgeInsets.all(20),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: maxExtent,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.68,
          ),
          itemCount: galleries.length,
          itemBuilder: (context, index) {
            final gallery = galleries[index];
            return GalleryCard(
              gallery: gallery,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DetailPage(gallery: gallery),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
