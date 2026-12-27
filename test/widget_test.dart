import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/models.dart';
import 'package:gallery/sources/folder_source.dart';

void main() {
  test('scan finds only images, newest first, and groups them by day', () async {
    final root = await Directory.systemTemp.createTemp('gallery_test');
    addTearDown(() => root.delete(recursive: true));
    final sub = await Directory('${root.path}/trip').create();

    Future<void> add(String path, DateTime modified) async {
      final file = await File(path).writeAsBytes([0]);
      await file.setLastModified(modified);
    }

    await add('${root.path}/old.JPG', DateTime(2025, 1, 1, 12));
    await add('${sub.path}/new.png', DateTime(2026, 5, 2, 12));
    await add('${sub.path}/also_new.webp', DateTime(2026, 5, 2, 9));
    await add('${root.path}/notes.txt', DateTime(2026, 5, 2, 12));
    await add('${root.path}/.hidden.jpg', DateTime(2026, 5, 2, 12));

    final items = await scanFolder(root);
    expect(items.map((i) => i.name), ['new.png', 'also_new.webp', 'old.JPG']);

    final groups = groupByDay(items);
    expect(groups.map((g) => g.items.length), [2, 1]);
  });
}
