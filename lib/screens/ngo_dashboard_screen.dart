import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';

class NgoDashboardScreen extends StatefulWidget {
  const NgoDashboardScreen({super.key});

  @override
  State<NgoDashboardScreen> createState() => _NgoDashboardScreenState();
}

class _NgoDashboardScreenState extends State<NgoDashboardScreen> {

  Future<void> _handleLogout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color brandGreen = Color(0xFFD2E7C4);
    const Color lightGrayBackground = Color(0xFFEEEEEE);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: lightGrayBackground,
        appBar: AppBar(
          backgroundColor: brandGreen,
          elevation: 2,
          title: const Text(
            'NGO Operations Central',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 24),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              tooltip: 'Logout',
              onPressed: _handleLogout,
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.black45,
            indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.warning_amber_rounded), text: 'Incoming Requests'),
              Tab(icon: Icon(Icons.assignment_turned_in_rounded), text: 'Active Cases'),
            ],
          ),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('rescue_reports')
              .orderBy('timestamp', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Error loading data: ${snapshot.error}'));
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: brandGreen));
            }

            final allDocs = snapshot.data!.docs;
            final pendingReports = allDocs.where((doc) => doc['status'] == 'Pending').toList();
            final acceptedReports = allDocs.where((doc) => doc['status'] == 'Accepted').toList();

            return TabBarView(
              children: [
                _buildReportList(pendingReports, isPendingTab: true),
                _buildReportList(acceptedReports, isPendingTab: false),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildReportList(List<QueryDocumentSnapshot> reportDocs, {required bool isPendingTab}) {
    if (reportDocs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isPendingTab ? Icons.pets : Icons.check_circle_outline, size: 64, color: Colors.black26),
            const SizedBox(height: 12),
            Text(
              isPendingTab ? 'No incoming requests at the moment!' : 'No active rescue operations.',
              style: const TextStyle(color: Colors.black45, fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reportDocs.length,
      itemBuilder: (context, index) {
        final report = reportDocs[index];
        final String docId = report.id;

        final Map<String, dynamic>? dataMap = report.data() as Map<String, dynamic>?;
        final String? imageUrl = dataMap != null && dataMap.containsKey('imageUrl')
            ? report['imageUrl'] as String?
            : null;

        return Card(
          color: Colors.white,
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      report['title'] ?? 'Unknown Case',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isPendingTab ? const Color(0xFFFFEAEA) : const Color(0xFFE2F3E2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        report['status'],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isPendingTab ? Colors.red : Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Condition: ${report['condition']}',
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54),
                ),
                const SizedBox(height: 12),

                if (imageUrl != null && imageUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        imageUrl,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 180,
                            color: const Color(0xFFF5F5F5),
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFD2E7C4)),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.all(8),
                            child: const Row(
                              children: [
                                Icon(Icons.broken_image_outlined, color: Colors.amber),
                                SizedBox(width: 8),
                                Text('Attached photo could not be fetched.', style: TextStyle(fontSize: 12, color: Colors.black54)),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                const Text(
                  'Description:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54, fontSize: 13),
                ),
                Text(
                  report['description'] ?? '',
                  style: const TextStyle(color: Colors.black54, height: 1.3),
                ),
                const Divider(height: 24, thickness: 0.5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        final double lat = (report['latitude'] as num).toDouble();
                        final double lng = (report['longitude'] as num).toDouble();
                        final String title = report['title'] ?? 'Rescue Case';

                        showModalBottomSheet(
                          context: context,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                          ),
                          builder: (context) {
                            return SizedBox(
                              height: MediaQuery.of(context).size.height * 0.5,
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                                child: GoogleMap(
                                  initialCameraPosition: CameraPosition(
                                    target: LatLng(lat, lng),
                                    zoom: 15.0,
                                  ),
                                  myLocationButtonEnabled: false,
                                  markers: {
                                    Marker(
                                      markerId: MarkerId(docId),
                                      position: LatLng(lat, lng),
                                      infoWindow: InfoWindow(
                                        title: title,
                                        snippet: 'Condition: ${report['condition']}',
                                      ),
                                      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
                                    ),
                                  },
                                ),
                              ),
                            );
                          },
                        );
                      },
                      icon: const Icon(Icons.location_on, color: Colors.blueAccent, size: 18),
                      label: const Text('View Location', style: TextStyle(color: Colors.blueAccent)),
                    ),
                    if (isPendingTab)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0084FF),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          await FirebaseFirestore.instance
                              .collection('rescue_reports')
                              .doc(docId)
                              .update({'status': 'Accepted'});

                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Accepted case: ${report['title']}')),
                          );
                        },
                        child: const Text('Accept Request', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      )
                    else
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.green),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          await FirebaseFirestore.instance
                              .collection('rescue_reports')
                              .doc(docId)
                              .update({'status': 'Resolved'});
                        },
                        icon: const Icon(Icons.check, color: Colors.green, size: 16),
                        label: const Text('Mark Resolved', style: TextStyle(color: Colors.green)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}