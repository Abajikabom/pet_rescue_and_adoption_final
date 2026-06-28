import 'package:flutter/material.dart';
import '../services/database_service.dart';

class NgoRegistrationScreen extends StatefulWidget {
  final String email;
  final String password;

  const NgoRegistrationScreen({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  State<NgoRegistrationScreen> createState() => _NgoRegistrationScreenState();
}

class _NgoRegistrationScreenState extends State<NgoRegistrationScreen> {
  int currentStep = 1;
  bool _isLoading = false;

  final TextEditingController ngoCertController = TextEditingController();
  final TextEditingController societyCertController = TextEditingController();
  final TextEditingController charityCertController = TextEditingController();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController regNumController = TextEditingController();
  final TextEditingController yearController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  final TextEditingController repNameController = TextEditingController();
  final TextEditingController passportController = TextEditingController();
  final TextEditingController authLetterController = TextEditingController();
  final TextEditingController apptLetterController = TextEditingController();
  final TextEditingController socialController = TextEditingController();

  @override
  void dispose() {
    ngoCertController.dispose(); societyCertController.dispose(); charityCertController.dispose();
    nameController.dispose(); regNumController.dispose(); yearController.dispose();
    emailController.dispose(); addressController.dispose(); phoneController.dispose();
    repNameController.dispose(); passportController.dispose(); authLetterController.dispose();
    apptLetterController.dispose(); socialController.dispose();
    super.dispose();
  }

  Future<void> _submitNgoApplication() async {
    // Basic structural validation check
    if (nameController.text.trim().isEmpty || regNumController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill out the organization name and registration number!')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final Map<String, dynamic> ngoSpecializedData = {
        'certificates': {
          'ngoCertificateUrl': ngoCertController.text.trim(),
          'societyCertificateUrl': societyCertController.text.trim(),
          'charityCertificateUrl': charityCertController.text.trim(),
        },
        'organizationInfo': {
          'name': nameController.text.trim(),
          'registrationNumber': regNumController.text.trim(),
          'yearEstablished': yearController.text.trim(),
          'email': emailController.text.trim(),
          'address': addressController.text.trim(),
          'contactNumber': phoneController.text.trim(),
        },
        'representativeVerification': {
          'name': repNameController.text.trim(),
          'idOrPassport': passportController.text.trim(),
          'authorizationLetterUrl': authLetterController.text.trim(),
          'appointmentLetterUrl': apptLetterController.text.trim(),
          'socialMediaLink': socialController.text.trim(),
        }
      };

      await DatabaseService().registerProfile(
        email: widget.email,
        password: widget.password,
        role: 'NGO',
        specializedData: ngoSpecializedData,
      );

      if (!mounted) return;
      _showPendingVerificationDialog();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submission Error: $e'), backgroundColor: const Color(0xFFBA4A4A)),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleNextStep() {
    if (currentStep < 3) {
      setState(() => currentStep++);
    } else {
      _submitNgoApplication();
    }
  }

  void _handleBackStep() {
    if (currentStep > 1) {
      setState(() => currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  void _showPendingVerificationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28.0)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.pets, size: 48, color: Colors.black54),
                const SizedBox(height: 20),
                const Text(
                  'Pending Verification',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: 140,
                  height: 44,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Application Submitted! Returning to Login.')),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.black26),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('OK', style: TextStyle(color: Colors.black87, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color backgroundGreen = Color(0xFFD2E7C4);

    return Scaffold(
      backgroundColor: backgroundGreen,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: _handleBackStep,
        ),
        title: const Text(
          'NGO Verification Form',
          style: TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                currentStep == 1
                    ? 'NGO\nVerification\nRequirement'
                    : currentStep == 2
                    ? 'Organization\nInformation'
                    : 'Representative\nVerification',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
              ),
              const SizedBox(height: 32),

              if (currentStep == 1) _buildStep1Fields()
              else if (currentStep == 2) _buildStep2Fields()
              else _buildStep3Fields(),

              const SizedBox(height: 48),

              Center(
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.black87)
                    : GestureDetector(
                  onTap: _handleNextStep,
                  child: SizedBox(
                    width: double.infinity,
                    height: 150.0,
                    child: Image.asset(
                      'assets/images/upload_button.png',
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCE7B2),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          currentStep == 3 ? 'Upload & Submit' : 'Next Step',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1Fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputFieldLabel('NGO Registration Certificate'),
        _buildTextField(ngoCertController),
        const SizedBox(height: 20),
        _buildInputFieldLabel('Society Registration Certificate'),
        _buildTextField(societyCertController),
        const SizedBox(height: 20),
        _buildInputFieldLabel('Charity/Foundation Registration Certificate'),
        _buildTextField(charityCertController),
      ],
    );
  }

  Widget _buildStep2Fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputFieldLabel('NGO Name'),
        _buildTextField(nameController),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Registration Number'),
        _buildTextField(regNumController),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Year Established'),
        _buildTextField(yearController, keyboardType: TextInputType.number),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Official Email Address'),
        _buildTextField(emailController, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Official Address'),
        _buildTextField(addressController, maxLines: 2),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Contact Number'),
        _buildTextField(phoneController, keyboardType: TextInputType.phone),
      ],
    );
  }

  Widget _buildStep3Fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputFieldLabel('Name'),
        _buildTextField(repNameController),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Identification Number / Passport'),
        _buildTextField(passportController),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Authorization Letter'),
        _buildTextField(authLetterController),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Appointment Letter'),
        _buildTextField(apptLetterController),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Social Media Link'),
        _buildTextField(socialController, keyboardType: TextInputType.url),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20.0), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildInputFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
      child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black87)),
    );
  }
}