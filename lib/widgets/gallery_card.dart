import 'package:flutter/material.dart';

import '../models/gallery.dart';
import '../services/storage_service.dart';

class GalleryCard extends StatelessWidget {
  const GalleryCard({super.key, required this.gallery, required this.onTap});

  final Gallery gallery;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: gallery.coverUrl.isEmpty
                  ? const Center(child: Icon(Icons.image_not_supported, size: 40))
                  : Image.network(
                      gallery.coverUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      headers: {
                        if (StorageService.instance.cookie.isNotEmpty)
                          'Cookie': StorageService.instance.cookie,
                      },
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image, size: 40),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    gallery.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.25),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (gallery.category.isNotEmpty) gallery.category,
                      if (gallery.pages > 0) '${gallery.pages} 页',
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
