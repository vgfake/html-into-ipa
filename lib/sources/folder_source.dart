import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import 'media_source.dart';

const imageExtensions = {'.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'};

bool isImagePath(String path) {
  final lower = path.toLowerCase();
  return imageExtensions.any(lower.endsWith);
}

String fileName(String path) => path.split(Platform.pathSeparator).last;

class FileItem extends MediaItem {
  FileItem(this.file, this.date);

  final File file;

  @override
  final DateTime date;

  @override
  String get id => file.path;

  @override
  String get name => fileName(file.path);

  @override
  Widget thumbnail() => Image.file(
        file,
        fit: BoxFit.cover,
        cacheWidth: 400,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
      );

  @override
  Widget full() => Image.file(
        file,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
      );

  @override
  Future<String?> filePath() async => file.path;

  @override
  Future<String> details() async {
    final size = await file.length();
    return '${file.path}\n${(size / 1024 / 1024).toStringAsFixed(2)} MB\n$date';
  }
}

/// Finds images below [root], newest first. Skips hidden and unreadable folders.
Future<List<FileItem>> scanFolder(Directory root) async {
  final found = <FileItem>[];
  final pending = <Directory>[root];
  while (pending.isNotEmpty) {
    final directory = pending.removeLast();
    try {
      await for (final entry in directory.list(followLinks: false)) {
        if (fileName(entry.path).startsWith('.')) continue;
        if (entry is Directory) {
          pending.add(entry);
        } else if (entry is File && isImagePath(entry.path)) {
          final stat = await entry.stat();
          found.add(FileItem(entry, stat.modified));
        }
      }
    } on FileSystemException {
      // No permission for this folder: leave it out.
    }
  }
  found.sort((a, b) => b.date.compareTo(a.date));
  return found;
}

class FolderSource extends MediaSource {
  FolderSource(this.prefs);

  final SharedPreferences prefs;
  static const _key = 'photoFolder';

  String? get _folder {
    final saved = prefs.getString(_key);
    if (saved != null) return saved;
    final home = Platform.environment[Platform.isWindows ? 'USERPROFILE' : 'HOME'];
    if (home == null) return null;
    return '$home${Platform.pathSeparator}Pictures';
  }

  @override
  Future<LoadResult> load() async {
    final folder = _folder;
    if (folder == null || !await Directory(folder).exists()) {
      return const LoadResult(LoadStatus.needsFolder);
    }
    final items = await scanFolder(Directory(folder));

    final byFolder = <String, List<MediaItem>>{};
    for (final item in items) {
      byFolder.putIfAbsent(item.file.parent.path, () => []).add(item);
    }
    final albums = [
      for (final entry in byFolder.entries)
        Album(
          id: entry.key,
          name: fileName(entry.key),
          count: entry.value.length,
          cover: entry.value.first,
          loadItems: () async => entry.value,
        ),
    ];
    return LoadResult(LoadStatus.ok, items: items, albums: albums);
  }

  @override
  Future<Set<String>> delete(List<MediaItem> items) async {
    final deleted = <String>{};
    for (final item in items) {
      try {
        await File(item.id).delete();
        deleted.add(item.id);
      } on FileSystemException {
        // Locked or read only: report it as not deleted.
      }
    }
    return deleted;
  }

  @override
  Future<void> changeAccess() async {
    final chosen = await getDirectoryPath(confirmButtonText: 'Use this folder');
    if (chosen != null) await prefs.setString(_key, chosen);
  }
}
