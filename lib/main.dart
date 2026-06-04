import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const SenpaiWindApp());
}

class SenpaiWindApp extends StatelessWidget {
  const SenpaiWindApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '先輩風メーター',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4FC3F7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
