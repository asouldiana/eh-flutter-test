import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../pages/detail_page.dart';
import 'gallery_card.dart';

/// Adaptive grid: more columns as the window grows, like Kazumi.
/// Phones (<600px) get 2 columns with tighter padding.
class GalleryGrid extends StatelessWidget {
  const GalleryGrid({super.key, required this.galleries, this.onTapGallery, this.onLongPressGallery});

  final List<Gallery> galleries;

  /// Override tap handling (e.g. extension-source favorites).
  final void Function(Gallery gallery)? onTapGallery;
  final void Function(Gallery gallery)? onLongPressGallery;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final phone = width < 600;
        final maxExtent = phone
            ? 180.0
            : width > 1600
                ? 230.0
                : width > 1100
                    ? 250.0
                    : 280.0;
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(phone?16:28,12,phone?16:28,20),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: maxExtent,
            mainAxisSpacing: phone ? 18 : 26,
            crossAxisSpacing: phone ? 14 : 18,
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
