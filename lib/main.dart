// lib/main.dart
import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Added for FirebaseAuth settings
import 'package:flutter/foundation.dart'; // Added to check for kDebugMode

// 1. Mark the main function as async
void main() async {
  // 2. Ensure Flutter bindings are ready before interacting with native OS channels
  WidgetsFlutterBinding.ensureInitialized();

  // 3. Await the background database initialization sequence
  await Firebase.initializeApp();

  // 4. Force bypass local native Android reCAPTCHA/Integrity handshakes during development
  if (kDebugMode) {
    try {
      await FirebaseAuth.instance.setSettings(
        appVerificationDisabledForTesting: true,
      );
      print("Firebase Auth verification checks successfully bypassed for debugging.");
    } catch (e) {
      print("Failed to set testing settings: $e");
    }
  }

  // 5. Run your application safely
  runApp(const PetRescueApp());
}

class PetRescueApp extends StatelessWidget {
  const PetRescueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paws Rescue',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.orange,
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}