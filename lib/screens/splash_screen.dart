import 'package:flutter/material.dart';
import 'login_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const Color backgroundGreen = Color(0xFFD2E7C4);
    const Color textDarkGreen = Color(0xFF0A3C16);

    return Scaffold(
      backgroundColor: backgroundGreen,
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned(
              top: MediaQuery.of(context).padding.top + 40,
              left: 32,
              right: 32,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/images/paws_text.png',
                      width: MediaQuery.of(context).size.width * 0.65,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.pets, size: 80, color: textDarkGreen),
                    ),
                  ),
                  const SizedBox(height: 70),
                  const Text(
                    'Be part of\nsomething\ngood',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: textDarkGreen,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 0,
              left: -50,
              right: -50,
              child: Transform.scale(
                scale: 1.8,
                alignment: Alignment.bottomCenter,
                child: Image.asset(
                  'assets/images/pet_illustration.png',
                  height: MediaQuery.of(context).size.height * 0.40,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Container(),
                ),
              ),
            ),
            Positioned(
              bottom: 30,
              left: 24,
              right: 24,
              child: SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF9800),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'NEXT SCREEN',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}