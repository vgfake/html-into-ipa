import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../actions.dart';
import '../gallery_controller.dart';
import '../models.dart';

/// Full screen photos: swipe or arrow keys to move, pinch or scroll to zoom.
class ViewerScreen extends StatefulWidget {
  const ViewerScreen({
    super.key,
    required this.controller,
    required this.items,
    required this.start,
  });

  final GalleryController controller;
  final List<MediaItem> items;
  final int start;

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late final List<MediaItem> _items = List.of(widget.items);
  late final PageController _pages = PageController(initialPage: widget.start);
  final _zoom = TransformationController();
  late int _index = widget.start;
  bool _zoomed = false;

  MediaItem get _current => _items[_index];

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _zoom.value = Matrix4.identity();
    _zoomed = false;
  }

  void _go(int step) {
    final target = _index + step;
    if (target < 0 || target >= _items.length) return;
    _pages.animateToPage(target,
        duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  }

  Future<void> _delete() async {
    final item = _current;
    final deleted =
        await confirmAndDelete(context, widget.controller, [item]);
    if (!mounted || !deleted.contains(item.id)) return;
    if (_items.length == 1) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _resetZoom();
      _items.removeAt(_index);
      if (_index >= _items.length) _index = _items.length - 1;
    });
    _pages.jumpToPage(_index);
  }

  Future<void> _info() async {
    String text;
    try {
      text = await _current.details();
    } catch (e) {
      text = 'Could not read details: $e';
    }
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SelectableText(text),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(1),
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text('${_index + 1} / ${_items.length}'),
            actions: [
              ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) {
                  final favorite = widget.controller.isFavorite(_current);
                  return IconButton(
                    tooltip: favorite ? 'Remove favorite' : 'Add favorite',
                    icon: Icon(
                        favorite ? Icons.favorite : Icons.favorite_border),
                    onPressed: () =>
                        widget.controller.toggleFavorite(_current),
                  );
                },
              ),
              if (canShare)
                Builder(
                  builder: (button) => IconButton(
                    tooltip: 'Share',
                    icon: const Icon(Icons.share),
                    onPressed: () => shareItems(button, [_current]),
                  ),
                ),
              IconButton(
                tooltip: 'Details',
                icon: const Icon(Icons.info_outline),
                onPressed: _info,
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
            ],
          ),
          body: PageView.builder(
            controller: _pages,
            // While zoomed in, dragging pans the photo instead of swiping.
            physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
            itemCount: _items.length,
            onPageChanged: (i) => setState(() {
              _resetZoom();
              _index = i;
            }),
            itemBuilder: (context, i) => InteractiveViewer(
              key: ValueKey(_items[i].id),
              transformationController: i == _index ? _zoom : null,
              maxScale: 6,
              onInteractionEnd: (_) {
                final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
                if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
              },
              child: SizedBox.expand(child: _items[i].full()),
            ),
          ),
        ),
      ),
    );
  }
}
