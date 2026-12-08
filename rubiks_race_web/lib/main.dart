// === lib/main.dart ===


import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/start_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Firebase 초기화 (웹용)
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyChR8ei_d1YWnFf1eBS1iX45OBS2ipUEHM",
      authDomain: "qubik-run.firebaseapp.com",
      projectId: "qubik-run",
      storageBucket: "qubik-run.appspot.com",
      messagingSenderId: "452259948931",
      appId: "1:452259948931:web:04c2a5ccd23662a6b92eb6",
    ),
  );
  
  runApp(const RubiksRaceApp());
}

class RubiksRaceApp extends StatelessWidget {
  const RubiksRaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Qubik RUN',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFFF0F0F0),
      ),
      home: const StartScreen(),
    );
  }
}
