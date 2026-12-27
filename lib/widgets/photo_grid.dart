import 'package:flutter/material.dart';

import '../actions.dart';
import '../gallery_controller.dart';
import '../models.dart';
import '../screens/viewer_screen.dart';

/// Date grouped grid with long press multi select.
class PhotoGrid extends StatefulWidget {
  const PhotoGrid({
    super.key,
    required this.controller,
    required this.items,
    this.emptyText = 'No photos yet',
  });

  final GalleryController controller;
  final List<MediaItem> items;
  final String emptyText;

  @override
  State<PhotoGrid> createState() => _PhotoGridState();
}

class _PhotoGridState extends State<PhotoGrid> {
  static const _sizes = [80.0, 120.0, 180.0, 260.0];
  int _size = 1;
  final Set<String> _selected = {};

  List<MediaItem> get _selectedItems =>
      widget.items.where((item) => _selected.contains(item.id)).toList();

  void _toggle(MediaItem item) {
    setState(() {
      if (!_selected.remove(item.id)) _selected.add(item.id);
    });
  }

  void _open(MediaItem item) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ViewerScreen(
        controller: widget.controller,
        items: widget.items,
        start: widget.items.indexOf(item),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return Center(child: Text(widget.emptyText));
    final groups = groupByDay(widget.items);
    final localizations = MaterialLocalizations.of(context);

    return Column(
      children: [
        _toolbar(context),
        Expanded(
          child: CustomScrollView(
            slivers: [
              for (final group in groups) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                    child: Text(
                      localizations.formatFullDate(group.day),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ),
                SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: _sizes[_size],
                    mainAxisSpacing: 2,
                    crossAxisSpacing: 2,
                  ),
                  itemCount: group.items.length,
                  itemBuilder: (context, index) => _tile(group.items[index]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _toolbar(BuildContext context) {
    final chosen = _selectedItems;
    if (chosen.isEmpty) {
      return Align(
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Smaller photos',
              icon: const Icon(Icons.zoom_out),
              onPressed: _size > 0 ? () => setState(() => _size--) : null,
            ),
            IconButton(
              tooltip: 'Bigger photos',
              icon: const Icon(Icons.zoom_in),
              onPressed:
                  _size < _sizes.length - 1 ? () => setState(() => _size++) : null,
            ),
          ],
        ),
      );
    }
    return Row(
      children: [
        IconButton(
          tooltip: 'Clear selection',
          icon: const Icon(Icons.close),
          onPressed: () => setState(_selected.clear),
        ),
        Expanded(child: Text('${chosen.length} selected')),
        if (canShare)
          Builder(
            builder: (button) => IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share),
              onPressed: () => shareItems(button, chosen),
            ),
          ),
        IconButton(
          tooltip: 'Delete',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final deleted =
                await confirmAndDelete(context, widget.controller, chosen);
            if (mounted) setState(() => _selected.removeAll(deleted));
          },
        ),
      ],
    );
  }

  Widget _tile(MediaItem item) {
    final selected = _selected.contains(item.id);
    return GestureDetector(
      key: ValueKey(item.id),
      onTap: () => _selected.isEmpty ? _open(item) : _toggle(item),
      onLongPress: () => _toggle(item),
      onSecondaryTap: () => _toggle(item), // Right click on desktop.
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: item.thumbnail(),
          ),
          if (widget.controller.isFavorite(item))
            const Positioned(
              left: 4,
              bottom: 4,
              child: Icon(Icons.favorite, size: 16, color: Colors.white),
            ),
          if (selected) ...[
            const ColoredBox(color: Colors.black38),
            const Center(child: Icon(Icons.check_circle, color: Colors.white)),
          ],
        ],
      ),
    );
  }
}
