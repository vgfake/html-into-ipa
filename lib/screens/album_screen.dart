import 'package:flutter/material.dart';

import '../gallery_controller.dart';
import '../models.dart';
import '../widgets/photo_grid.dart';

class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key, required this.controller, required this.album});

  final GalleryController controller;
  final Album album;

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  List<MediaItem>? _items;
  Object? _error;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    if (widget.controller.loading) return;
    try {
      // Use the fresh album after a delete or refresh.
      final matches = widget.controller.result.albums
          .where((album) => album.id == widget.album.id);
      final items =
          matches.isEmpty ? <MediaItem>[] : await matches.first.loadItems();
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: Text(widget.album.name)),
      body: SafeArea(
        child: _error != null
            ? Center(child: Text('Could not open album: $_error'))
            : items == null
                ? const Center(child: CircularProgressIndicator())
                : PhotoGrid(controller: widget.controller, items: items),
      ),
    );
  }
}
