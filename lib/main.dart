import 'package:flutter/material.dart';

import 'screens/login.dart';
import 'screens/splashscreen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Manos Barbearia',
      home: const SplashScreen(nextScreen: LoginScreen()),
    );
  }
}
