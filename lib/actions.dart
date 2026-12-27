import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'gallery_controller.dart';
import 'models.dart';

/// Linux has no system share sheet for files.
bool get canShare => !Platform.isLinux;

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

Future<void> shareItems(BuildContext context, List<MediaItem> items) async {
  // iPad needs to know where the share popup should point.
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    final paths = await Future.wait(items.map((item) => item.filePath()));
    final files = [for (final path in paths.whereType<String>()) XFile(path)];
    if (files.isEmpty) throw const FileSystemException('No file to share');
    await SharePlus.instance.share(
      ShareParams(files: files, sharePositionOrigin: origin),
    );
  } catch (e) {
    if (context.mounted) showMessage(context, 'Could not share: $e');
  }
}

/// Returns the ids that were deleted (empty if the user cancelled).
Future<Set<String>> confirmAndDelete(
  BuildContext context,
  GalleryController controller,
  List<MediaItem> items,
) async {
  final count = items.length == 1 ? '1 photo' : '${items.length} photos';
  final permanent = Platform.isWindows || Platform.isLinux;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text('Delete $count?'),
      content: Text(permanent
          ? 'The files are removed from your disk. This cannot be undone.'
          : 'This removes them from your photo library, not only from this app.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true) return {};
  try {
    final deleted = await controller.delete(items);
    if (deleted.length < items.length && context.mounted) {
      showMessage(context, 'Some photos were not deleted.');
    }
    return deleted;
  } catch (e) {
    if (context.mounted) showMessage(context, 'Could not delete: $e');
    return {};
  }
}
