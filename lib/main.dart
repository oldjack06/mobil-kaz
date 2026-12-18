import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const HattusaKuluckaApp());
}

class HattusaKuluckaApp extends StatelessWidget {
  const HattusaKuluckaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hattuşa Kuluçka',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF15803D)),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
