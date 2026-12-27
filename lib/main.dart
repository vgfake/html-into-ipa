import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery_controller.dart';
import 'screens/home_screen.dart';
import 'sources/media_source.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = GalleryController(MediaSource.forPlatform(prefs), prefs);
  runApp(GalleryApp(controller: controller));
  controller.load();
}

class GalleryApp extends StatelessWidget {
  const GalleryApp({super.key, required this.controller});

  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
          colorSchemeSeed: const Color(0xFF3B73E8),
          brightness: brightness,
        );
    return MaterialApp(
      title: 'Gallery',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: HomeScreen(controller: controller),
    );
  }
}
