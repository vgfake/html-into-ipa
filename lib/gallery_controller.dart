import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'sources/media_source.dart';

class GalleryController extends ChangeNotifier {
  GalleryController(this.source, this.prefs)
      : favorites = (prefs.getStringList(_favoritesKey) ?? []).toSet() {
    source.watch(() {
      // The system sends many change events at once, so wait for a quiet moment.
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 600), load);
    });
  }

  static const _favoritesKey = 'favorites';

  final MediaSource source;
  final SharedPreferences prefs;
  final Set<String> favorites;

  LoadResult result = const LoadResult(LoadStatus.ok);
  bool loading = true;
  String? error;

  Timer? _debounce;
  int _request = 0;

  List<MediaItem> get items => result.items;

  List<MediaItem> get favoriteItems =>
      items.where((item) => favorites.contains(item.id)).toList();

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    notifyListeners();
    try {
      final loaded = await source.load();
      if (request != _request) return; // A newer load is running.
      result = loaded;
      error = null;
    } catch (e) {
      if (request != _request) return;
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> changeAccess() async {
    await source.changeAccess();
    await load();
  }

  bool isFavorite(MediaItem item) => favorites.contains(item.id);

  Future<void> toggleFavorite(MediaItem item) async {
    if (!favorites.remove(item.id)) favorites.add(item.id);
    notifyListeners();
    await prefs.setStringList(_favoritesKey, favorites.toList());
  }

  Future<Set<String>> delete(List<MediaItem> targets) async {
    final deleted = await source.delete(targets);
    if (deleted.isNotEmpty) {
      favorites.removeAll(deleted);
      await prefs.setStringList(_favoritesKey, favorites.toList());
      await load();
    }
    return deleted;
  }
}
