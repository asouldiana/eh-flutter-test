import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../pages/detail_page.dart';
import 'gallery_card.dart';

/// Adaptive grid: more columns as the window grows, like Kazumi.
/// Phones (<600px) get a fixed 3-column poster grid (Kazumi mobile).
class GalleryGrid extends StatelessWidget {
  const GalleryGrid({super.key, required this.galleries, this.onTapGallery, this.onLongPressGallery, this.controller});

  final List<Gallery> galleries;

  /// Override tap handling (e.g. extension-source favorites).
  final void Function(Gallery gallery)? onTapGallery;
  final void Function(Gallery gallery)? onLongPressGallery;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final phone = width < 600;
        final maxExtent = width > 1600
                ? 230.0
                : width > 1100
                    ? 250.0
                    : 280.0;
        return GridView.builder(
          controller: controller,
          padding: EdgeInsets.fromLTRB(phone?16:28,12,phone?16:28,20),
          gridDelegate: phone
              // Phone Kazumi: fixed 3 poster columns.
              ? const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.52,
                )
              : SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: maxExtent,
                  mainAxisSpacing: 26,
                  crossAxisSpacing: 18,
                  childAspectRatio: 0.60,
                ),
          itemCount: galleries.length,
          itemBuilder: (context, index) {
            final gallery = galleries[index];
            return GestureDetector(
              onLongPress: onLongPressGallery == null
                  ? null
                  : () => onLongPressGallery!(gallery),
              child: GalleryCard(
              gallery: gallery,
              onTap: () {
                if (onTapGallery != null) {
                  onTapGallery!(gallery);
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DetailPage(gallery: gallery),
                    ),
                  );
                }
              },
              ),
            );
          },
        );
      },
    );
  }
}
