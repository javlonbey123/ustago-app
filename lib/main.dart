import 'package:flutter/material.dart';

import 'home.dart';
import 'splash.dart';

const yellow = Color(0xFFFFCC00);
const ink = Color(0xFF17181C);
const grey = Color(0xFFF3F4F6);

void main() => runApp(const UstaGoApp());

class UstaGoApp extends StatelessWidget {
  const UstaGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UstaGo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: yellow),
        scaffoldBackgroundColor: Colors.white,
      ),
      routes: {
        '/': (_) => const SplashScreen(),
        '/home': (_) => const HomeScreen(),
      },
    );
  }
}
