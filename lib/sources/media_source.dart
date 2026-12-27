import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import 'folder_source.dart';
import 'library_source.dart';

enum LoadStatus { ok, limited, denied, needsFolder }

class LoadResult {
  const LoadResult(this.status, {this.items = const [], this.albums = const []});

  final LoadStatus status;

  /// All photos, newest first.
  final List<MediaItem> items;
  final List<Album> albums;
}

abstract class MediaSource {
  /// Phones and Macs have a system photo library. Windows and Linux use a folder.
  static MediaSource forPlatform(SharedPreferences prefs) {
    if (Platform.isWindows || Platform.isLinux) return FolderSource(prefs);
    return LibrarySource();
  }

  Future<LoadResult> load();

  /// Returns the ids that were really deleted.
  Future<Set<String>> delete(List<MediaItem> items);

  /// Asks the user to change what the app can see.
  Future<void> changeAccess();

  void watch(void Function() onChange) {}
}
