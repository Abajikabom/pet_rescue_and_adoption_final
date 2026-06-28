import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {

  Future<void> _handleLogout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error signing out: $e'), backgroundColor: const Color(0xFFBA4A4A)),
      );
    }
  }

  Future<void> _handleAction(String uid, String name, String action) async {
    try {
      if (action == 'Approved') {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'status': 'Approved',
        });
      } else {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'status': 'Rejected',
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Application for "$name" has been $action!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e'), backgroundColor: const Color(0xFFBA4A4A)),
      );
    }
  }

  void _showDetailsDialog(Map<String, dynamic> data, String orgName, String type) {
    showDialog(
      context: context,
      builder: (context) {
        bool isNgo = type == 'NGO';
        List<Widget> detailRows = [];

        if (isNgo) {
          final info = data['organizationInfo'] ?? {};
          final rep = data['representativeVerification'] ?? {};
          final certs = data['certificates'] ?? {};

          detailRows = [
            _buildSectionHeader('Organization Information'),
            _buildDetailField('NGO Name', info['name']),
            _buildDetailField('Registration No.', info['registrationNumber']),
            _buildDetailField('Year Established', info['yearEstablished']),
            _buildDetailField('Official Email', info['email']),
            _buildDetailField('Official Phone', info['contactNumber']),
            _buildDetailField('Official Address', info['address']),
            const Divider(height: 32),
            _buildSectionHeader('Representative Details'),
            _buildDetailField('Rep Name', rep['name']),
            _buildDetailField('ID / Passport', rep['idOrPassport']),
            _buildDetailField('Social Media Link', rep['socialMediaLink']),
            _buildDetailField('Authorization Letter Path/URL', rep['authorizationLetterUrl']),
            _buildDetailField('Appointment Letter Path/URL', rep['appointmentLetterUrl']),
            const Divider(height: 32),
            _buildSectionHeader('Uploaded Certificates'),
            _buildDetailField('NGO Cert Path/URL', certs['ngoCertificateUrl']),
            _buildDetailField('Society Cert Path/URL', certs['societyCertificateUrl']),
            _buildDetailField('Charity Cert Path/URL', certs['charityCertificateUrl']),
          ];
        } else {
          final basic = data['basicInformation'] ?? {};
          final docs = data['verificationDocuments'] ?? {};
          final address = data['proofOfAddress'] ?? {};
          final additional = data['additionalProof'] ?? {};

          detailRows = [
            _buildSectionHeader('Basic Shelter Information'),
            _buildDetailField('Shelter Name', basic['shelterName']),
            _buildDetailField('Contact Person', basic['contactPerson']),
            _buildDetailField('Email Address', basic['email']),
            _buildDetailField('Phone Number', basic['phoneNumber']),
            _buildDetailField('Shelter Address', basic['address']),
            const Divider(height: 32),
            _buildSectionHeader('Verification Documents'),
            _buildDetailField('Business Reg. Path/URL', docs['businessRegistrationUrl']),
            _buildDetailField('Shelter License Path/URL', docs['shelterLicenseUrl']),
            _buildDetailField('SSM Registration Path/URL', docs['ssmRegistrationUrl']),
            const Divider(height: 32),
            _buildSectionHeader('Proof Of Address'),
            _buildDetailField('Utility Bill Path/URL', address['utilityBillUrl']),
            _buildDetailField('Rental Agreement Path/URL', address['rentalAgreementUrl']),
            _buildDetailField('Property Ownership Path/URL', address['propertyOwnershipUrl']),
            _buildDetailField('Social Media Links', address['socialMediaLinks']),
            const Divider(height: 32),
            _buildSectionHeader('Additional Proof'),
            _buildDetailField('Facility Photos Path/URL', additional['operationsPhotosUrl']),
            _buildDetailField('Rescue Activities Path/URL', additional['rescuePhotosUrl']),
            _buildDetailField('Vet/Partner Details', additional['partnerDetails']),
          ];
        }

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  orgName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                ),
              ),
              Chip(
                label: Text(type, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                backgroundColor: isNgo ? const Color(0xFFB5D3A2) : const Color(0xFFFCE7B2),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: detailRows,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close Review', style: TextStyle(color: Colors.black54, fontSize: 16)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey),
      ),
    );
  }

  Widget _buildDetailField(String label, dynamic value) {
    final displayValue = (value == null || value.toString().trim().isEmpty) ? 'Not Provided' : value.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54, fontSize: 14),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              displayValue,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp is Timestamp) {
      DateTime date = timestamp.toDate();
      return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    }
    return 'Recent';
  }

  @override
  Widget build(BuildContext context) {
    const Color backgroundGreen = Color(0xFFD2E7C4);
    const Color itemCardColor = Color(0xFFE8F3E3);

    return Scaffold(
      backgroundColor: backgroundGreen,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Admin Console',
          style: TextStyle(color: Colors.black87, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.black87),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('role', whereIn: ['NGO', 'Shelter'])
              .where('status', isEqualTo: 'Pending')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.black87));
            }

            final pendingDocs = snapshot.data?.docs ?? [];

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Verification Queue',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Review and manage pending organization registrations (${pendingDocs.length} pending)',
                    style: const TextStyle(fontSize: 15, color: Colors.black54, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 24),

                  Expanded(
                    child: pendingDocs.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline, size: 64, color: Colors.white.withValues(alpha: 0.7)),
                          const SizedBox(height: 16),
                          const Text(
                            'All caught up!',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black54),
                          ),
                          const Text(
                            'No pending applications to review.',
                            style: TextStyle(fontSize: 14, color: Colors.black45),
                          ),
                        ],
                      ),
                    )
                        : ListView.builder(
                      itemCount: pendingDocs.length,
                      itemBuilder: (context, index) {
                        final doc = pendingDocs[index];
                        final data = doc.data() as Map<String, dynamic>;

                        final String uid = doc.id;
                        final String type = data['role'] ?? 'NGO';
                        final String email = data['email'] ?? 'No Email Provided';
                        final String dateString = _formatTimestamp(data['createdAt']);
                        final bool isNgo = type == 'NGO';

                        String orgName = 'Unnamed Organization';
                        String contactPerson = 'Not Provided';

                        if (isNgo) {
                          orgName = data['organizationInfo']?['name'] ?? 'Unnamed NGO';
                          contactPerson = data['representativeVerification']?['name'] ?? 'N/A';
                        } else {
                          orgName = data['basicInformation']?['shelterName'] ?? 'Unnamed Shelter';
                          contactPerson = data['basicInformation']?['contactPerson'] ?? 'N/A';
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: itemCardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.black87, width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isNgo ? const Color(0xFFB5D3A2) : const Color(0xFFFCE7B2),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.black87, width: 0.5),
                                    ),
                                    child: Text(
                                      type,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87),
                                    ),
                                  ),
                                  Text(
                                    dateString,
                                    style: const TextStyle(color: Colors.black45, fontSize: 13),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              Text(
                                orgName,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                              const SizedBox(height: 6),
                              Text('Contact: $contactPerson', style: const TextStyle(color: Colors.black54, fontSize: 14)),
                              Text('Email: $email', style: const TextStyle(color: Colors.black54, fontSize: 14)),
                              const SizedBox(height: 16),

                              TextButton.icon(
                                onPressed: () => _showDetailsDialog(data, orgName, type),
                                icon: const Icon(Icons.assignment, color: Colors.blueGrey, size: 20),
                                label: const Text(
                                  'Review All Application Details',
                                  style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                                ),
                              ),
                              const SizedBox(height: 12),

                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _handleAction(uid, orgName, 'Rejected'),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Colors.black38),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      child: const Text('Deny', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _handleAction(uid, orgName, 'Approved'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        elevation: 1,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          side: const BorderSide(color: Colors.black87, width: 1),
                                        ),
                                      ),
                                      child: const Text('Approve', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              )
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}