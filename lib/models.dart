import 'package:flutter/widgets.dart';

/// One photo, wherever it comes from.
abstract class MediaItem {
  String get id;
  String get name;
  DateTime get date;

  /// Small square preview for the grid.
  Widget thumbnail();

  /// Large image for the full screen viewer.
  Widget full();

  /// Path of a real file on disk, used for sharing.
  Future<String?> filePath();

  Future<String> details();
}

class Album {
  const Album({
    required this.id,
    required this.name,
    required this.count,
    required this.cover,
    required this.loadItems,
  });

  final String id;
  final String name;
  final int count;
  final MediaItem? cover;
  final Future<List<MediaItem>> Function() loadItems;
}

class DayGroup {
  const DayGroup(this.day, this.items);

  final DateTime day;
  final List<MediaItem> items;
}

/// Splits a newest-first list into one group per calendar day.
List<DayGroup> groupByDay(List<MediaItem> items) {
  final groups = <DayGroup>[];
  for (final item in items) {
    final day = DateTime(item.date.year, item.date.month, item.date.day);
    if (groups.isEmpty || groups.last.day != day) {
      groups.add(DayGroup(day, <MediaItem>[]));
    }
    groups.last.items.add(item);
  }
  return groups;
}
