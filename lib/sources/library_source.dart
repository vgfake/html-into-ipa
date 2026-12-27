import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../models.dart';
import 'media_source.dart';

class LibraryItem extends MediaItem {
  LibraryItem(this.asset);

  final AssetEntity asset;

  @override
  String get id => asset.id;

  @override
  String get name => asset.title ?? 'Photo';

  @override
  DateTime get date => asset.createDateTime;

  @override
  Widget thumbnail() => AssetEntityImage(
        asset,
        isOriginal: false,
        thumbnailSize: const ThumbnailSize.square(300),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
      );

  // A large preview instead of the original, so HEIC and RAW photos also show.
  @override
  Widget full() => AssetEntityImage(
        asset,
        isOriginal: false,
        thumbnailSize: const ThumbnailSize.square(2560),
        thumbnailFormat: ThumbnailFormat.jpeg,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
      );

  @override
  Future<String?> filePath() async => (await asset.file)?.path;

  @override
  Future<String> details() async {
    final title = await asset.titleAsync;
    return '$title\n${asset.width} × ${asset.height}\n${asset.createDateTime}';
  }
}

class LibrarySource extends MediaSource {
  static const _pageSize = 500;

  // Ask for photos only. The default also asks for videos, which the app
  // does not declare on Android.
  Future<PermissionState> _askPermission() =>
      PhotoManager.requestPermissionExtend(
        requestOption: const PermissionRequestOption(
          androidPermission: AndroidPermission(
            type: RequestType.image,
            mediaLocation: false,
          ),
        ),
      );

  @override
  Future<LoadResult> load() async {
    final permission = await _askPermission();
    if (!permission.hasAccess) return const LoadResult(LoadStatus.denied);

    final paths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      filterOption: FilterOptionGroup(
        orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
      ),
    );

    var items = <MediaItem>[];
    final albums = <Album>[];
    for (final path in paths) {
      if (path.isAll) {
        items = await _itemsOf(path);
        continue;
      }
      final count = await path.assetCountAsync;
      if (count == 0) continue;
      final first = await path.getAssetListPaged(page: 0, size: 1);
      albums.add(Album(
        id: path.id,
        name: path.name,
        count: count,
        cover: first.isEmpty ? null : LibraryItem(first.first),
        loadItems: () => _itemsOf(path),
      ));
    }

    return LoadResult(
      permission == PermissionState.limited ? LoadStatus.limited : LoadStatus.ok,
      items: items,
      albums: albums,
    );
  }

  Future<List<MediaItem>> _itemsOf(AssetPathEntity path) async {
    final items = <MediaItem>[];
    for (var page = 0;; page++) {
      final assets = await path.getAssetListPaged(page: page, size: _pageSize);
      items.addAll(assets.map(LibraryItem.new));
      if (assets.length < _pageSize) return items;
    }
  }

  @override
  Future<Set<String>> delete(List<MediaItem> items) async {
    final deleted = await PhotoManager.editor.deleteWithIds(
      items.map((item) => item.id).toList(),
    );
    return deleted.toSet();
  }

  @override
  Future<void> changeAccess() async {
    final permission = await _askPermission();
    if (permission == PermissionState.limited && !Platform.isMacOS) {
      await PhotoManager.presentLimited(type: RequestType.image);
    } else {
      await PhotoManager.openSetting();
    }
  }

  @override
  void watch(void Function() onChange) {
    PhotoManager.addChangeCallback((MethodCall _) => onChange());
    PhotoManager.startChangeNotify();
  }
}
