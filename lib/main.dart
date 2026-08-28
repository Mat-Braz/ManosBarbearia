import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'screens/login.dart';
import 'screens/splashscreen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyC5zzGccEK61GTmVqMoY7QkIdoTs38t7eA",
        authDomain: "manosbarbearia.firebaseapp.com",
        projectId: "manosbarbearia",
        storageBucket: "manosbarbearia.firebasestorage.app",
        messagingSenderId: "641035210857",
        appId: "1:641035210857:web:7640d3aedc7c6944d492f8",
      ),
    );
  } catch (error) {
    debugPrint('Firebase não foi inicializado: $error');
  }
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
