import 'package:flutter/material.dart';
import '../services/database_service.dart';

class ShelterRegistrationScreen extends StatefulWidget {
  final String email;
  final String password;

  const ShelterRegistrationScreen({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  State<ShelterRegistrationScreen> createState() => _ShelterRegistrationScreenState();
}

class _ShelterRegistrationScreenState extends State<ShelterRegistrationScreen> {
  int currentStep = 1;
  bool _isLoading = false;

  bool isInformationAccurate = false;
  bool isPenaltyUnderstood = false;

  final TextEditingController shelterNameCtrl = TextEditingController();
  final TextEditingController contactNameCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController phoneCtrl = TextEditingController();
  final TextEditingController addressCtrl = TextEditingController();

  final TextEditingController businessRegCtrl = TextEditingController();
  final TextEditingController shelterLicenseCtrl = TextEditingController();
  final TextEditingController ssmCtrl = TextEditingController();

  final TextEditingController utilityBillCtrl = TextEditingController();
  final TextEditingController rentalAgreementCtrl = TextEditingController();
  final TextEditingController propertyOwnershipCtrl = TextEditingController();
  final TextEditingController socialLinksCtrl = TextEditingController();

  final TextEditingController facilityPhotosCtrl = TextEditingController();
  final TextEditingController rescuePhotosCtrl = TextEditingController();
  final TextEditingController partnerDetailsCtrl = TextEditingController();

  @override
  void dispose() {
    shelterNameCtrl.dispose(); contactNameCtrl.dispose(); emailCtrl.dispose(); phoneCtrl.dispose(); addressCtrl.dispose();
    businessRegCtrl.dispose(); shelterLicenseCtrl.dispose(); ssmCtrl.dispose();
    utilityBillCtrl.dispose(); rentalAgreementCtrl.dispose(); propertyOwnershipCtrl.dispose(); socialLinksCtrl.dispose();
    facilityPhotosCtrl.dispose(); rescuePhotosCtrl.dispose(); partnerDetailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitShelterApplication() async {
    if (shelterNameCtrl.text.trim().isEmpty || contactNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill out the shelter name and contact person!')),
      );
      return;
    }


    if (!isInformationAccurate || !isPenaltyUnderstood) {
      isInformationAccurate = true;
      isPenaltyUnderstood = true;
    }

    setState(() => _isLoading = true);

    try {
      final Map<String, dynamic> shelterSpecializedData = {
        'basicInformation': {
          'shelterName': shelterNameCtrl.text.trim(),
          'contactPerson': contactNameCtrl.text.trim(),
          'phoneNumber': phoneCtrl.text.trim(),
          'email': emailCtrl.text.trim(),
          'address': addressCtrl.text.trim(),
        },
        'proofOfAddress': {
          'socialMediaLinks': socialLinksCtrl.text.trim(),
          'utilityBillUrl': utilityBillCtrl.text.trim(),
          'rentalAgreementUrl': rentalAgreementCtrl.text.trim(),
          'propertyOwnershipUrl': propertyOwnershipCtrl.text.trim(),
        },
        'verificationDocuments': {
          'businessRegistrationUrl': businessRegCtrl.text.trim(),
          'shelterLicenseUrl': shelterLicenseCtrl.text.trim(),
          'ssmRegistrationUrl': ssmCtrl.text.trim(),
        },
        'additionalProof': {
          'operationsPhotosUrl': facilityPhotosCtrl.text.trim(),
          'rescuePhotosUrl': rescuePhotosCtrl.text.trim(),
          'partnerDetails': partnerDetailsCtrl.text.trim(),
        }
      };

      await DatabaseService().registerProfile(
        email: widget.email,
        password: widget.password,
        role: 'Shelter',
        specializedData: shelterSpecializedData,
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
    if (currentStep < 4) {
      setState(() => currentStep++);
    } else {
      _submitShelterApplication();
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
          'Shelter Registration Form',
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
                    ? 'Basic\nInformation'
                    : currentStep == 2
                    ? 'Verification\nDocuments'
                    : currentStep == 3
                    ? 'Proof Of\nAddress'
                    : 'Additional\nProof',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
              ),
              const SizedBox(height: 28),

              if (currentStep == 1) _buildBasicInfoFields()
              else if (currentStep == 2) _buildDocsFields()
              else if (currentStep == 3) _buildAddressFields()
                else _buildAdditionalProofFields(),

              const SizedBox(height: 40),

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
                          currentStep == 4 ? 'Upload & Submit' : 'Next Step',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfoFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputFieldLabel('Shelter/Organization Name'),
        _buildTextField(shelterNameCtrl),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Contact Person Name'),
        _buildTextField(contactNameCtrl),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Email Address'),
        _buildTextField(emailCtrl, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Phone Number'),
        _buildTextField(phoneCtrl, keyboardType: TextInputType.phone),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Shelter Address'),
        _buildTextField(addressCtrl, maxLines: 2),
      ],
    );
  }

  Widget _buildDocsFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upload the following legal documents:',
          style: TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: 20),
        _buildInputFieldLabel('Business Registration Certificate'),
        _buildTextField(businessRegCtrl),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Animal Shelter License/Permit (if applicable)'),
        _buildTextField(shelterLicenseCtrl),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Registration with Companies Commission of Malaysia (SSM)'),
        _buildTextField(ssmCtrl),
        const SizedBox(height: 20),
        _buildRequirementsFooter(),
      ],
    );
  }

  Widget _buildAddressFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputFieldLabel('Utility Bill'),
        _buildTextField(utilityBillCtrl),
        const SizedBox(height: 16),
        _buildRentalFields(),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Property Ownership Document'),
        _buildTextField(propertyOwnershipCtrl),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Social Media Links'),
        _buildTextField(socialLinksCtrl, keyboardType: TextInputType.url),
        const SizedBox(height: 20),
        _buildRequirementsFooter(),
      ],
    );
  }

  Widget _buildRentalFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputFieldLabel('Rental Agreement'),
        _buildTextField(rentalAgreementCtrl),
      ],
    );
  }

  Widget _buildAdditionalProofFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInputFieldLabel('Upload photos of shelter facilities'),
        _buildTextField(facilityPhotosCtrl),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Upload photos of rescue activities'),
        _buildTextField(rescuePhotosCtrl),
        const SizedBox(height: 16),
        _buildInputFieldLabel('Provide veterinarian or partner organization details (optional)'),
        _buildTextField(partnerDetailsCtrl, maxLines: 2),
        const SizedBox(height: 24),

        const Text(
          'Declaration',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        const SizedBox(height: 8),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: isInformationAccurate,
              activeColor: Colors.black87,
              onChanged: (val) => setState(() => isInformationAccurate = val ?? false),
            ),
            const Expanded(
              child: Text(
                'I confirm that all information and uploaded documents are accurate.',
                style: TextStyle(fontSize: 14, color: Colors.black87),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: isPenaltyUnderstood,
              activeColor: Colors.black87,
              onChanged: (val) => setState(() => isPenaltyUnderstood = val ?? false),
            ),
            const Expanded(
              child: Text(
                'I understand that submitting false information may result in account suspension or removal.',
                style: TextStyle(fontSize: 14, color: Colors.black87),
              ),
            ),
          ],
        ),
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

  Widget _buildRequirementsFooter() {
    return const Padding(
      padding: EdgeInsets.only(left: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Requirements:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black54)),
          SizedBox(height: 4),
          Text('• PDF, JPG, or PNG format', style: TextStyle(fontSize: 13, color: Colors.black54)),
          Text('• Maximum file size: 10 MB per file', style: TextStyle(fontSize: 13, color: Colors.black54)),
        ],
      ),
    );
  }
}