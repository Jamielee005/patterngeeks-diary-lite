import 'package:flutter/material.dart';
import 'screens/diary_screen.dart';

void main() {
  runApp(const DiaryApp());
}

class DiaryApp extends StatelessWidget {
  const DiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PatternGeeks Diary',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF16213E),
        useMaterial3: true,
      ),
      home: const DiaryScreen(),
    );
  }
}
