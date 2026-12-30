import 'package:flutter/material.dart';
import 'screens/goose_auth_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HattusaApp());
}

class HattusaApp extends StatelessWidget {
  const HattusaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hattuşa Kaz Çiftliği',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14532D)),
        useMaterial3: true,
      ),
      home: const GooseAuthGate(),
    );
  }
}