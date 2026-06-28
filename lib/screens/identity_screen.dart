import 'package:flutter/material.dart';
import 'ngo_registration_screen.dart';
import 'shelter_registration_screen.dart';
import '../services/database_service.dart';

class IdentityScreen extends StatefulWidget {
  final String verifiedEmail;
  final String chosenPassword;

  const IdentityScreen({
    super.key,
    required this.verifiedEmail,
    required this.chosenPassword,
  });

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  String selectedIdentity = "";
  bool _isLoading = false;

  Future<void> _registerStandardUser() async {
    setState(() => _isLoading = true);
    try {
      await DatabaseService().registerProfile(
        email: widget.verifiedEmail,
        password: widget.chosenPassword,
        role: 'User',
      );

      if (!mounted) return;


      Navigator.of(context).popUntil((route) => route.isFirst);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration Successful! Please Log In.'),
          backgroundColor: Color(0xFF5E8B4B),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration Failed: $e'), backgroundColor: const Color(0xFFBA4A4A)),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color backgroundGreen = Color(0xFFD2E7C4);
    const Color selectedColor = Color(0xFFB5D3A2);
    const Color unselectedColor = Color(0xFFE8F3E3);

    return Scaffold(
      backgroundColor: backgroundGreen,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
          child: Column(
            children: [
              const SizedBox(height: 40),

              Image.asset(
                'assets/images/choose_your_identity_word.png',
                width: MediaQuery.of(context).size.width * 0.85,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Text(
                  'Choose Your Identity',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 60),

              _buildIdentityOption("NGO", selectedIdentity == "NGO", () {
                if (!_isLoading) setState(() => selectedIdentity = "NGO");
              }, unselectedColor, selectedColor),

              const SizedBox(height: 20),

              _buildIdentityOption("Shelter", selectedIdentity == "Shelter", () {
                if (!_isLoading) setState(() => selectedIdentity = "Shelter");
              }, unselectedColor, selectedColor),

              const SizedBox(height: 20),

              _buildIdentityOption("User", selectedIdentity == "User", () {
                if (!_isLoading) setState(() => selectedIdentity = "User");
              }, unselectedColor, selectedColor),

              const Spacer(),

              _isLoading
                  ? const CircularProgressIndicator(color: Colors.black87)
                  : GestureDetector(
                onTap: () {
                  if (selectedIdentity.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please select an identity first!')),
                    );
                  } else if (selectedIdentity == "NGO") {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NgoRegistrationScreen(
                          email: widget.verifiedEmail,
                          password: widget.chosenPassword,
                        ),
                      ),
                    );
                  } else if (selectedIdentity == "Shelter") {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ShelterRegistrationScreen(
                          email: widget.verifiedEmail,
                          password: widget.chosenPassword,
                        ),
                      ),
                    );
                  } else if (selectedIdentity == "User") {
                    _registerStandardUser();
                  }
                },
                child: Opacity(
                  opacity: selectedIdentity.isEmpty ? 0.6 : 1.0,
                  child: SizedBox(
                    width: double.infinity,
                    height: 150.0,
                    child: Image.asset(
                      'assets/images/confirm_button.png',
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCE7B2),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.black87),
                        ),
                        alignment: Alignment.center,
                        child: const Text('Confirm', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIdentityOption(String label, bool isSelected, VoidCallback onTap, Color unselected, Color selected) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 65,
        decoration: BoxDecoration(
          color: isSelected ? selected : unselected,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.black,
            width: 1,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ] : [],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 22,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: Colors.black,
          ),
        ),
      ),
    );
  }
}