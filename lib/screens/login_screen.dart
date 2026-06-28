import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'register_screen.dart';
import 'user_dashboard_screen.dart';
import 'ngo_dashboard_screen.dart';
import 'shelter_dashboard_screen.dart';
import 'admin_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showAccessDeniedDialog({required String title, required String message}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
          title: Row(
            children: [
              const Icon(Icons.lock_clock, color: Colors.orangeAccent),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(message, style: const TextStyle(fontSize: 15, height: 1.3)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleBypassLogin() async {
    String emailInput = emailController.text.trim();
    String passwordInput = passwordController.text.trim();

    if (emailInput.isEmpty || passwordInput.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both your email and password.')),
      );
      return;
    }

    if (emailInput == "admin" && passwordInput == "admin123") {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const AdminScreen()),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final QuerySnapshot userQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: emailInput)
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        throw Exception('No account found matching this email address.');
      }

      final DocumentSnapshot userDoc = userQuery.docs.first;
      final Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

      if (userData['password'] != passwordInput) {
        throw Exception('Incorrect password sequence. Try again!');
      }

      final String role = userData['role'] ?? 'User';
      final String status = userData['status'] ?? 'Pending';

      if (role == 'NGO' || role == 'Shelter') {
        if (status == 'Pending') {
          _showAccessDeniedDialog(
            title: 'Application Pending',
            message: 'Your organization application is still undergoing manual verification review by our administrator queue. Please check back later!',
          );
          return;
        } else if (status == 'Rejected') {
          _showAccessDeniedDialog(
            title: 'Application Declined',
            message: 'Regrettably, your organization registration request has been declined by administration.',
          );
          return;
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Welcome back, ${role == 'NGO' ? (userData['organizationInfo']?['name'] ?? 'NGO') : role == 'Shelter' ? (userData['basicInformation']?['shelterName'] ?? 'Shelter') : emailInput}!'),
          backgroundColor: Colors.green,
        ),
      );

      if (role == 'NGO') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const NgoDashboardScreen()),
        );
      } else if (role == 'Shelter') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => ShelterDashboardScreen(shelterId: userDoc.id)),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => UserDashboardScreen(currentUserId: userDoc.id)),
        );
      }

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: const Color(0xFFBA4A4A),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color backgroundGreen = Color(0xFFD2E7C4);
    const Color inputFieldWhite = Colors.white;
    const Color textDark = Colors.black87;

    return Scaffold(
      backgroundColor: backgroundGreen,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Image.asset(
                'assets/images/welcome_word.png',
                width: MediaQuery.of(context).size.width * 0.70,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Text(
                  'WELCOME !',
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.black),
                ),
              ),
              const SizedBox(height: 48),
              const Text('Email', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: textDark)),
              const SizedBox(height: 8),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: inputFieldWhite,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24.0), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Password', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: textDark)),
              const SizedBox(height: 8),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: inputFieldWhite,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24.0), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 36),
              Center(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(color: Colors.black, fontSize: 15),
                    children: [
                      const TextSpan(text: 'Don’t have an account yet ? Register '),
                      TextSpan(
                        text: 'here',
                        style: const TextStyle(fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            if (!_isLoading) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const RegisterScreen()),
                              );
                            }
                          },
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.03),
              Center(
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.black87)
                    : GestureDetector(
                  onTap: _handleBypassLogin,
                  child: SizedBox(
                    width: double.infinity,
                    height: 200.0,
                    child: Image.asset(
                      'assets/images/log_in_button.png',
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 80,
                        decoration: BoxDecoration(color: Colors.amber[200], borderRadius: BorderRadius.circular(24)),
                        alignment: Alignment.center,
                        child: const Text('Log In', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}