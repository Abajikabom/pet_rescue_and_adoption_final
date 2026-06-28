import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'identity_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController otpController = TextEditingController();

  bool _isOtpSent = false;
  bool _isVerified = false;
  bool _isLoading = false;
  String _realGeneratedOtp = "";

  int _countdownSeconds = 60;
  Timer? _timer;

  // Emailjs configurations
  final String _emailJsServiceId = 'service_e2mk4yh';
  final String _emailJsTemplateId = 'template_e9f5boc';
  final String _emailJsPublicKey = 'zXLFM4qInKnerIqzM';

  // Function to send otp to email
  Future<void> _sendLiveEmailOtp() async {
    final emailTarget = emailController.text.trim();

    if (emailTarget.isEmpty || !emailTarget.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final random = Random();
    _realGeneratedOtp = (1000 + random.nextInt(9000)).toString();

    try {
      final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'origin': 'localhost',
        },
        body: jsonEncode({
          'service_id': _emailJsServiceId,
          'template_id': _emailJsTemplateId,
          'user_id': _emailJsPublicKey,
          'template_params': {
            'to_email': emailTarget,
            'email': emailTarget,
            'otp_code': _realGeneratedOtp,
          }
        }),
      );


      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _isOtpSent = true;
          _countdownSeconds = 60;
        });
        _startCountdownTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification code sent successfully to your inbox!')),
        );
      } else {
        throw Exception('EmailJS Server Response Failed: ${response.body}');
      }
    } catch (error) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to transmit OTP. Error: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startCountdownTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdownSeconds > 0) {
        setState(() => _countdownSeconds--);
      } else {
        _timer?.cancel();
      }
    });
  }

  void _verifyOtpCode() {
    if (otpController.text.trim() == _realGeneratedOtp && _realGeneratedOtp.isNotEmpty) {
      _timer?.cancel();
      setState(() => _isVerified = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email verified successfully!'), backgroundColor: Colors.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect code sequence. Try again!'), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _handleRegistrationSubmission() {
    if (!_isVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must verify your email identity first!')),
      );
      return;
    }

    if (passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an account password.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => IdentityScreen(
          verifiedEmail: emailController.text.trim(),
          chosenPassword: passwordController.text.trim(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    otpController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color backgroundGreen = Color(0xFFD2E7C4);

    return Scaffold(
      backgroundColor: backgroundGreen,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Create Account', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Verify your email inbox to proceed', style: TextStyle(fontSize: 16, color: Colors.black54)),
              const SizedBox(height: 36),

              const Text('Email Address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: emailController,
                      enabled: !_isVerified,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: 'name@example.com',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16.0), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _isLoading
                      ? const CircularProgressIndicator(color: Colors.black87)
                      : ElevatedButton(
                    onPressed: _isVerified || _countdownSeconds < 60 && _countdownSeconds > 0 ? null : _sendLiveEmailOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.black12,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(_isOtpSent ? 'Resend' : 'Get OTP'),
                  ),
                ],
              ),
              const SizedBox(height: 20),


              if (_isOtpSent && !_isVerified) ...[
                const Text('Enter 4-Digit OTP Code', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, letterSpacing: 8, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          counterText: "",
                          filled: true,
                          fillColor: Colors.white,
                          hintText: '••••',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16.0), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _verifyOtpCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB5D3A2),
                        foregroundColor: Colors.black87,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.black87)),
                      ),
                      child: const Text('Verify', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                if (_countdownSeconds > 0) ...[
                  const SizedBox(height: 6),
                  Text('Resend code available in $_countdownSeconds seconds', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                ],
                const SizedBox(height: 20),
              ],

              if (_isVerified) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFE8F3E3), borderRadius: BorderRadius.circular(12)),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Email Verified & Secured', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              const Text('Set Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Enter your password',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16.0), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 40),

              Center(
                child: GestureDetector(
                  onTap: _handleRegistrationSubmission,
                  child: SizedBox(
                    width: double.infinity,
                    height: 150.0,
                    child: Image.asset(
                      'assets/images/register_button.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.black87, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Continue Registration',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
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