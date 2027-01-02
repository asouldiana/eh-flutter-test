import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/gallery.dart';
import '../models/key_bindings.dart';
import '../services/download_service.dart';
import '../services/history_service.dart';
import '../services/eh_api.dart';
import '../services/storage_service.dart';

/// Reader: touch swipe (PageView) + tap left/right edge to turn pages,
/// tap centre to show/hide bars — for Android phones. Keyboard also works:
/// Right/Space next, Left prev, Down next, Up prev, Home first page,
/// End last page, Esc back. Keys are rebindable in Settings.
/// Android system back / swipe-back pops back to the detail page.
class ReaderPage extends StatefulWidget {
  const ReaderPage({
    super.key,
    required this.title,
    required this.pageUrls,
    this.initialPage = 0,
    this.directImages = false,
    this.gallery,
  });

  final String title;
  final List<String> pageUrls;
  final int initialPage;

  /// True when [pageUrls] are already direct image URLs (extension
  /// sources); false for E-Hentai image pages that need resolving.
  final bool directImages;

  /// When set, reading progress is recorded to history and the
  /// chapter can be downloaded from the app bar.
  final Gallery? gallery;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late final PageController _controller;
  late int _index;
  final Map<int, String> _imageCache = {};
  final FocusNode _focusNode = FocusNode();
  late final KeyBindings _bindings;
  bool _barsVisible = true;

  @override
  void initState() {
    super.initState();
    _index = widget.initialPage.clamp(0, widget.pageUrls.length - 1).toInt();
    _controller = PageController(initialPage: _index);
    _bindings = StorageService.instance.keyBindings;
    _record();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _record() {
    final g = widget.gallery;
    if (g != null) {
      HistoryService.instance.record(g, _index, widget.pageUrls.length);
    }
  }

  Future<void> _download() async {
    final g = widget.gallery;
    if (g == null || !widget.directImages) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final n = await DownloadService.instance
          .downloadImages(g.sourceId, g.id, widget.pageUrls);
      messenger.showSnackBar(SnackBar(content: Text('已下载 $n 页到本地')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('下载失败：$e')));
    }
  }

  void _goTo(int page) {
    final target = page.clamp(0, widget.pageUrls.length - 1).toInt();
    _controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final id = event.logicalKey.keyId;
    if (id == _bindings.nextPage ||
        id == _bindings.scrollDown ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _goTo(_index + 1);
    } else if (id == _bindings.prevPage || id == _bindings.scrollUp) {
      _goTo(_index - 1);
    } else if (id == _bindings.home) {
      _goTo(0);
    } else if (id == _bindings.end) {
      _goTo(widget.pageUrls.length - 1);
    } else if (id == _bindings.back) {
      Navigator.of(context).pop();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<String> _imageUrl(int index) async {
    final cached = _imageCache[index];
    if (cached != null) return cached;
    final url = widget.directImages
        ? widget.pageUrls[index]
        : await EhApi.instance.fetchImageUrl(widget.pageUrls[index]);
    _imageCache[index] = url;
    return url;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: _barsVisible
            ? AppBar(
                backgroundColor: Colors.black,
                title: Text(
                  '${widget.title}  (${_index + 1}/${widget.pageUrls.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  if (widget.gallery != null && widget.directImages)
                    IconButton(
                      tooltip: '下载本章',
                      icon: const Icon(Icons.download),
                      onPressed: _download,
                    ),
                ],
              )
            : null,
        body: GestureDetector(
          // Tap zones: left third = previous, right third = next,
          // centre = show/hide bars. Horizontal swipe is handled by
          // PageView itself; pinch zoom by InteractiveViewer.
          onTapUp: (details) {
            _focusNode.requestFocus();
            final width = MediaQuery.sizeOf(context).width;
            final x = details.globalPosition.dx;
            if (x < width / 3) {
              _goTo(_index - 1);
            } else if (x > width * 2 / 3) {
              _goTo(_index + 1);
            } else {
              setState(() => _barsVisible = !_barsVisible);
            }
          },
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.pageUrls.length,
            onPageChanged: (page) {
              setState(() => _index = page);
              _record();
            },
            itemBuilder: (context, index) {
              return FutureBuilder<String>(
                future: _imageUrl(index),
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError || snapshot.data == null) {
                    return Center(
                      child: Text(
                        '加载失败：${snapshot.error}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    );
                  }
                  return InteractiveViewer(
                    maxScale: 4,
                    child: Center(
                      child: Image.network(
                        snapshot.data!,
                        fit: BoxFit.contain,
                        headers: {
                          if (StorageService.instance.cookie.isNotEmpty)
                            'Cookie': StorageService.instance.cookie,
                        },
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image,
                          color: Colors.white,
                          size: 48,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        bottomNavigationBar: _barsVisible
            ? SafeArea(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => _goTo(_index - 1),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      Expanded(
                        child: Slider(
                          value: _index.toDouble(),
                          min: 0,
                          max: (widget.pageUrls.length - 1).toDouble(),
                          divisions: widget.pageUrls.length > 1
                              ? widget.pageUrls.length - 1
                              : null,
                          onChanged: (value) => _goTo(value.round()),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _goTo(_index + 1),
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
