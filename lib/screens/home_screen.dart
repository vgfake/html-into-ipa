import 'dart:io';

import 'package:flutter/material.dart';

import '../gallery_controller.dart';
import '../models.dart';
import '../sources/media_source.dart';
import '../widgets/photo_grid.dart';
import 'album_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final GalleryController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  static const _tabs = [
    (icon: Icons.photo_outlined, label: 'Photos'),
    (icon: Icons.photo_album_outlined, label: 'Albums'),
    (icon: Icons.favorite_outline, label: 'Favorites'),
  ];

  GalleryController get controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final desktopFolder = Platform.isWindows || Platform.isLinux;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(_tabs[_tab].label),
          actions: [
            if (desktopFolder)
              IconButton(
                tooltip: 'Choose photo folder',
                icon: const Icon(Icons.folder_open),
                onPressed: controller.changeAccess,
              ),
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: controller.load,
            ),
          ],
        ),
        // Side rail on wide screens, bottom bar on phones.
        body: Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: _tab,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: [
                  for (final tab in _tabs)
                    NavigationRailDestination(
                      icon: Icon(tab.icon),
                      label: Text(tab.label),
                    ),
                ],
              ),
            Expanded(child: _body()),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: [
                  for (final tab in _tabs)
                    NavigationDestination(icon: Icon(tab.icon), label: tab.label),
                ],
              ),
      ),
    );
  }

  Widget _body() {
    final status = controller.result.status;
    if (controller.error != null) {
      return _message('Something went wrong:\n${controller.error}', 'Try again',
          controller.load);
    }
    // Keep showing the old photos while refreshing.
    if (controller.loading && controller.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (status == LoadStatus.denied) {
      return _message('Allow access to your photos to see them here.',
          'Open settings', controller.changeAccess);
    }
    if (status == LoadStatus.needsFolder) {
      return _message('Choose the folder that holds your photos.',
          'Choose folder', controller.changeAccess);
    }

    return Column(
      children: [
        if (status == LoadStatus.limited)
          ListTile(
            title: const Text('You shared only some photos with this app.'),
            trailing: TextButton(
              onPressed: controller.changeAccess,
              child: const Text('Manage'),
            ),
          ),
        Expanded(
          child: switch (_tab) {
            0 => PhotoGrid(
                key: const ValueKey('photos'),
                controller: controller,
                items: controller.items,
              ),
            1 => _albums(controller.result.albums),
            _ => PhotoGrid(
                key: const ValueKey('favorites'),
                controller: controller,
                items: controller.favoriteItems,
                emptyText: 'Tap the heart on a photo to add it here',
              ),
          },
        ),
      ],
    );
  }

  Widget _message(String text, String button, VoidCallback onPressed) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onPressed, child: Text(button)),
            ],
          ),
        ),
      );

  Widget _albums(List<Album> albums) {
    if (albums.isEmpty) return const Center(child: Text('No albums'));
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final album = albums[index];
        return InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) =>
                AlbumScreen(controller: controller, album: album),
          )),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox.expand(
                    child: album.cover?.thumbnail() ?? const Icon(Icons.photo),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(album.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${album.count}',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        );
      },
    );
  }
}
