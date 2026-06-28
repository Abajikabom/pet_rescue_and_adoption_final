import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';

class UserDashboardScreen extends StatefulWidget {
  final String currentUserId;
  const UserDashboardScreen({super.key, required this.currentUserId});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  int _currentBottomNavIndex = 1;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _drawerType = "rescue";

  GoogleMapController? _mapController;
  Position? _currentPosition;
  final Set<Marker> _markers = {};

  String _searchQuery = "";
  String _selectedAnimalType = "All Animals";

  final String _googleApiKey = "AIzaSyAUmmRQVVj1_Mp0JbgfLKGu9ZtnIgMNrnA";

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  Future<void> _handleLogout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
    );
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    Position position = await Geolocator.getCurrentPosition();
    if (!mounted) return;
    setState(() {
      _currentPosition = position;
    });

    if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(position.latitude, position.longitude), 14.0),
      );
    }

    _fetchNearbyFacilities(position.latitude, position.longitude);
  }

  Future<void> _fetchNearbyFacilities(double lat, double lng) async {
    final String url = 'https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$lat,$lng&radius=5000&type=veterinary_care&key=$_googleApiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List;

        if (!mounted) return;
        setState(() {
          for (var place in results) {
            final double placeLat = place['geometry']['location']['lat'];
            final double placeLng = place['geometry']['location']['lng'];
            final String name = place['name'];

            _markers.add(
              Marker(
                markerId: MarkerId(place['place_id']),
                position: LatLng(placeLat, placeLng),
                infoWindow: InfoWindow(title: name, snippet: 'Verified Clinic/Shelter'),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              ),
            );
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetching places: $e");
    }
  }

  void _showReportDialog() {
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waiting for GPS location data...')),
      );
      return;
    }

    final TextEditingController titleController = TextEditingController();
    final TextEditingController conditionController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    XFile? pickedImage;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> pickImageSource() async {
                final ImagePicker picker = ImagePicker();
                final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
                if (image != null) {
                  setDialogState(() {
                    pickedImage = image;
                  });
                }
              }

              return AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                contentPadding: const EdgeInsets.all(20),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Report Rescue Location', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                      const SizedBox(height: 16),
                      const Text('Report Label / Title', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          hintText: 'e.g., SOS Injured Cat',
                          filled: true,
                          fillColor: const Color(0xFFEEEEEE),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Upload Image', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: pickImageSource,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 140,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEEEEE),
                            borderRadius: BorderRadius.circular(12),
                            image: pickedImage != null ? DecorationImage(image: FileImage(File(pickedImage!.path)), fit: BoxFit.cover) : null,
                          ),
                          child: pickedImage == null
                              ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.image, size: 42, color: Colors.black38),
                              SizedBox(height: 4),
                              Text('Tap to select photo', style: TextStyle(color: Colors.black38, fontSize: 12)),
                            ],
                          )
                              : Container(
                            alignment: Alignment.bottomRight,
                            padding: const EdgeInsets.all(8),
                            child: const CircleAvatar(backgroundColor: Colors.black54, radius: 16, child: Icon(Icons.edit, size: 16, color: Colors.white)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Condition', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: conditionController,
                        decoration: InputDecoration(
                          hintText: 'e.g., Broken leg, severe bleeding',
                          filled: true,
                          fillColor: const Color(0xFFEEEEEE),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Description', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Provide specific location details or extra notes...',
                          filled: true,
                          fillColor: const Color(0xFFEEEEEE),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0084FF),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () async {
                                if (titleController.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Please enter a Title.')));
                                  return;
                                }

                                try {
                                  final String reportTitle = titleController.text.trim();
                                  final String reportCondition = conditionController.text.trim();
                                  final String reportDesc = descriptionController.text.trim();
                                  final double currentLat = _currentPosition!.latitude;
                                  final double currentLng = _currentPosition!.longitude;

                                  showDialog(
                                    context: dialogContext,
                                    barrierDismissible: false,
                                    builder: (context) => const Center(child: CircularProgressIndicator()),
                                  );

                                  String imageUrl = "";
                                  if (pickedImage != null) {
                                    final bytes = await pickedImage!.readAsBytes();
                                    final String base64Image = base64Encode(bytes);
                                    final String imgBbApiKey = "3f7f8b2d472a3af8f69e30995ba8371c";

                                    final response = await http.post(
                                      Uri.parse('https://api.imgbb.com/1/upload?key=$imgBbApiKey'),
                                      body: {'image': base64Image},
                                    );

                                    if (response.statusCode == 200) {
                                      final Map<String, dynamic> jsonResponse = json.decode(response.body);
                                      imageUrl = jsonResponse['data']['url'];
                                    } else {
                                      throw Exception("Hosting upload failure");
                                    }
                                  }

                                  DocumentReference docRef = await FirebaseFirestore.instance.collection('rescue_reports').add({
                                    'title': reportTitle,
                                    'condition': reportCondition,
                                    'description': reportDesc,
                                    'latitude': currentLat,
                                    'longitude': currentLng,
                                    'imageUrl': imageUrl,
                                    'status': 'Pending',
                                    'timestamp': FieldValue.serverTimestamp(),
                                    'userId': widget.currentUserId,
                                  });

                                  if (!mounted) return;
                                  setState(() {
                                    _markers.add(
                                      Marker(
                                        markerId: MarkerId(docRef.id),
                                        position: LatLng(currentLat, currentLng),
                                        infoWindow: InfoWindow(title: reportTitle, snippet: 'Condition: $reportCondition'),
                                        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
                                      ),
                                    );
                                  });

                                  if (!dialogContext.mounted) return;
                                  Navigator.pop(dialogContext);
                                  Navigator.pop(dialogContext);

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Rescue report pinned successfully!'), backgroundColor: Colors.green),
                                  );
                                } catch (error) {
                                  if (!dialogContext.mounted) return;
                                  Navigator.pop(dialogContext);
                                  ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('Failed to submit: $error')));
                                }
                              },
                              child: const Text('Submit Report', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.black26),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            }
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    Color labelColor = Colors.red.shade800;
    Color containerColor = Colors.red.shade50;

    if (status == 'Accepted') {
      labelColor = Colors.orange.shade800;
      containerColor = Colors.orange.shade50;
    } else if (status == 'Resolved') {
      labelColor = Colors.green.shade800;
      containerColor = Colors.green.shade50;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: containerColor, borderRadius: BorderRadius.circular(12)),
      child: Text(status, style: TextStyle(color: labelColor, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildAdoptionDrawerContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(top: 60.0, left: 20.0, right: 20.0, bottom: 24.0),
          color: const Color(0xFFD2E7C4),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.assignment_turned_in_outlined, size: 40, color: Colors.white),
              SizedBox(height: 12),
              Text('Adoption Applications', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              Text('Real-time updates & history', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('adoption_applications').where('userId', isEqualTo: widget.currentUserId)
            .orderBy('timestamp', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final apps = snapshot.data!.docs;

              if (apps.isEmpty) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('No active adoption records found.', style: TextStyle(color: Colors.black45), textAlign: TextAlign.center),
                ));
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: apps.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final app = apps[index].data() as Map<String, dynamic>;
                  String status = app['status'] ?? 'Pending';
                  Color badgeColor = Colors.orange;
                  if (status == 'Accepted') badgeColor = Colors.green;
                  if (status == 'Denied') badgeColor = Colors.red;

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(app['petName'] ?? 'Pet Choice', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                              child: Text(status, style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 11)),
                            )
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text("Shelter: ${app['shelter'] ?? 'Provider'}", style: const TextStyle(color: Colors.black54, fontSize: 13)),
                        Text("Meeting: ${app['scheduledDate']} @ ${app['scheduledTime']}", style: const TextStyle(color: Colors.black38, fontSize: 12)),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        )
      ],
    );
  }


  Widget _buildDonationPortalContent(Color brandGreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(top: 54.0, left: 24.0, right: 24.0, bottom: 20.0),
          color: brandGreen,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Donations Portal', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white, size: 24),
                onPressed: _handleLogout,
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 24.0, top: 20.0, bottom: 8.0),
          child: Text(
            'Ongoing Campaigns',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('fundraising_events').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error loading campaigns: ${snapshot.error}'));
              }
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

              final campaigns = snapshot.data!.docs;

              if (campaigns.isEmpty) {
                return const Center(
                  child: Text('No active fundraising campaigns listed.', style: TextStyle(color: Colors.black38, fontSize: 15)),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                itemCount: campaigns.length,
                itemBuilder: (context, index) {
                  final data = campaigns[index].data() as Map<String, dynamic>;
                  final String title = data['title'] ?? 'Rescue Fund';
                  final String desc = data['description'] ?? '';
                  final String imageUrl = data['imageUrl'] ?? '';

                  return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CampaignDetailsScreen(campaignData: data, campaignId: campaigns[index].id),
                          ),
                        );
                      },
                      child: Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: imageUrl.isNotEmpty
                                ? Image.network(imageUrl, width: 85, height: 85, fit: BoxFit.cover)
                                : Container(
                              color: Colors.grey.shade200,
                              width: 85,
                              height: 85,
                              child: const Icon(Icons.image, color: Colors.grey),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  desc,
                                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color brandGreen = Color(0xFFD2E7C4);
    const Color lightGrayBackground = Color(0xFFF8F9FA);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: lightGrayBackground,
      endDrawer: Drawer(
        backgroundColor: Colors.white,
        child: _drawerType == "adoption"
            ? _buildAdoptionDrawerContent()
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 60.0, left: 20.0, right: 20.0, bottom: 24.0),
              color: brandGreen,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.history_toggle_off_rounded, size: 40, color: Colors.white),
                  SizedBox(height: 12),
                  Text('Rescue Tracking History', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('rescue_reports').where('userId', isEqualTo: widget.currentUserId)
                    .orderBy('timestamp', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final documents = snapshot.data!.docs;
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: documents.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = documents[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(item['title'] ?? 'Rescue Case', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                _buildStatusChip(item['status'] ?? 'Pending'),
                              ],
                            ),
                            Text('Condition: ${item['condition'] ?? 'Unknown'}', style: const TextStyle(fontSize: 13, color: Colors.black54)),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            )
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentBottomNavIndex,
        children: [
          Stack(
            children: [
              Positioned.fill(
                child: _currentPosition == null
                    ? const Center(child: CircularProgressIndicator())
                    : GoogleMap(
                  initialCameraPosition: CameraPosition(target: LatLng(_currentPosition!.latitude, _currentPosition!.longitude), zoom: 14.0),
                  myLocationEnabled: true,
                  markers: _markers,
                  onMapCreated: (controller) => _mapController = controller,
                ),
              ),
              Positioned(
                top: 0, left: 0, right: 0,
                child: Container(
                  padding: const EdgeInsets.only(top: 54.0, left: 24.0, right: 24.0, bottom: 20.0),
                  color: brandGreen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Animal Rescue Map', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.logout, color: Colors.white, size: 24),
                                onPressed: _handleLogout,
                              ),
                              IconButton(
                                  icon: const Icon(Icons.menu, size: 28, color: Colors.white),
                                  onPressed: () {
                                    setState(() => _drawerType = "rescue");
                                    _scaffoldKey.currentState!.openEndDrawer();
                                  }
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.add_location_alt_rounded, color: Colors.black87),
                          label: const Text(
                            'Report Rescue Case',
                            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _showReportDialog,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 24.0, right: 16.0, top: 16.0, bottom: 12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Give These Animals\nA Furever Home',
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.black, height: 1.15),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.logout, size: 26, color: Colors.black87),
                            onPressed: _handleLogout,
                          ),
                          IconButton(
                            icon: const Icon(Icons.assignment_outlined, size: 28, color: Colors.black87),
                            onPressed: () {
                              setState(() => _drawerType = "adoption");
                              _scaffoldKey.currentState!.openEndDrawer();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Search', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black45)),
                            const SizedBox(height: 6),
                            TextField(
                              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search, color: Colors.black45, size: 20),
                                hintText: 'Search companions...',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.black12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Animal Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black45)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: _selectedAnimalType,
                              dropdownColor: Colors.white,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.black12)),
                              ),
                              items: ['All Animals', 'Dog', 'Cat', 'Other'].map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(),
                              onChanged: (value) => setState(() => _selectedAnimalType = value ?? 'All Animals'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('adoption_listings').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                      final filteredListings = snapshot.data!.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final String name = (data['name'] ?? '').toString().toLowerCase();
                        final String breed = (data['breed'] ?? '').toString().toLowerCase();
                        final String type = (data['type'] ?? 'Dog').toString();

                        final bool matchesSearch = name.contains(_searchQuery) || breed.contains(_searchQuery);
                        final bool matchesType = _selectedAnimalType == "All Animals" || type.toLowerCase() == _selectedAnimalType.toLowerCase();
                        return matchesSearch && matchesType;
                      }).toList();

                      return GridView.builder(
                        padding: const EdgeInsets.all(24.0),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 0.74,
                        ),
                        itemCount: filteredListings.length,
                        itemBuilder: (context, index) {
                          final animalData = filteredListings[index].data() as Map<String, dynamic>;
                          animalData['id'] = filteredListings[index].id;
                          final String name = animalData['name'] ?? 'Unnamed';
                          final String breed = animalData['breed'] ?? 'Mixed Breed';
                          final String age = animalData['age'] ?? '3 years';
                          final String gender = animalData['gender'] ?? 'Male';
                          final String size = animalData['size'] ?? 'Large';
                          final String imageUrl = animalData['imageUrl'] ?? '';

                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => AnimalDetailsScreen(animalData: animalData, currentUserId: widget.currentUserId)),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: ClipRRect(
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                                            child: imageUrl.isNotEmpty
                                                ? Image.network(imageUrl, fit: BoxFit.cover)
                                                : Container(color: const Color(0xFFEFEFEF), child: const Icon(Icons.image)),
                                          ),
                                        ),
                                        Positioned(
                                          top: 10, right: 10,
                                          child: CircleAvatar(
                                            radius: 18,
                                            backgroundColor: Colors.black.withValues(alpha: 0.25),
                                            child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 18),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 2),
                                        Text(breed, style: const TextStyle(fontSize: 13, color: Colors.black45), maxLines: 1, overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 4),
                                        Text('$age . $gender . $size', style: const TextStyle(fontSize: 12, color: Colors.black38), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          _buildDonationPortalContent(brandGreen),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentBottomNavIndex,
        onTap: (index) => setState(() => _currentBottomNavIndex = index),
        selectedItemColor: Colors.black87,
        unselectedItemColor: Colors.black38,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: 'Rescue Map'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: 'Adoption'),
          BottomNavigationBarItem(icon: Icon(Icons.savings_outlined), label: 'Donation'),
        ],
      ),
    );
  }
}


class AnimalDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> animalData;
  final String currentUserId;

  const AnimalDetailsScreen({super.key, required this.animalData, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    final String name = animalData['name'] ?? 'Unnamed Pet';
    final String imageUrl = animalData['imageUrl'] ?? '';
    final String description = animalData['description'] ?? 'No description listed by the shelter.';

    final Map<String, String> detailsList = {};
    if (animalData['type'] != null) detailsList['Animal Type'] = animalData['type'];
    if (animalData['breed'] != null) detailsList['Breed / Species'] = animalData['breed'];
    if (animalData['age'] != null) detailsList['Age'] = animalData['age'];
    if (animalData['gender'] != null) detailsList['Gender'] = animalData['gender'];
    if (animalData['size'] != null) detailsList['Size Category'] = animalData['size'];
    if (animalData['shelter'] != null) detailsList['Shelter Provider'] = animalData['shelter'];
    if (animalData['location'] != null) detailsList['Listed Region'] = animalData['location'];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: MediaQuery.of(context).size.height * 0.44,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                    child: imageUrl.isNotEmpty
                        ? Image.network(imageUrl, fit: BoxFit.cover)
                        : Container(color: const Color(0xFFEEEEEE), child: const Icon(Icons.pets, size: 64, color: Colors.black26)),
                  ),
                ),
                Positioned(
                  top: 50,
                  left: 20,
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: 0.9),
                    radius: 20,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, size: 16, color: Colors.black87),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.black87)),
                      const CircleAvatar(
                        radius: 22,
                        backgroundColor: Color(0xFF757575),
                        child: Icon(Icons.favorite_rounded, color: Colors.white, size: 20),
                      )
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('About', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 8),
                  Text(description, style: const TextStyle(fontSize: 15, color: Colors.black54, height: 1.4)),
                  const SizedBox(height: 28),
                  if (detailsList.isNotEmpty) ...[
                    const Text('Pet Specifications', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.black12, width: 0.5),
                      ),
                      child: Column(
                        children: detailsList.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(entry.key, style: const TextStyle(fontSize: 14, color: Colors.black45, fontWeight: FontWeight.w500)),
                                Text(entry.value, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                  Center(
                    child: SizedBox(
                      width: MediaQuery.of(context).size.width * 0.8,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFDE9A6),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => UserAdoptionFormScreen(animalData: animalData, currentUserId: currentUserId)),
                          );
                        },
                        child: const Text(
                          'Submit Adoption Application',
                          style: TextStyle(color: Colors.black87, fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}


class UserAdoptionFormScreen extends StatefulWidget {
  final Map<String, dynamic> animalData;
  final String currentUserId;
  const UserAdoptionFormScreen({super.key, required this.animalData, required this.currentUserId});

  @override
  State<UserAdoptionFormScreen> createState() => _UserAdoptionFormScreenState();
}

class _UserAdoptionFormScreenState extends State<UserAdoptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _icController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _postcodeController = TextEditingController();
  final TextEditingController _occupationController = TextEditingController();

  Widget _buildFormLabelAndField(String text, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 6),
          TextFormField(
            controller: ctrl,
            validator: (value) => value == null || value.isEmpty ? "Field cannot be left blank" : null,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD2E7C4),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: Colors.black87)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('About\nYou', style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900, color: Colors.white, height: 1.0)),
              const SizedBox(height: 24),
              _buildFormLabelAndField('Full Name', _nameController),
              _buildFormLabelAndField('IC / Passport', _icController),
              _buildFormLabelAndField('Phone Number', _phoneController),
              _buildFormLabelAndField('Address 1', _addressController),
              _buildFormLabelAndField('Poscode', _postcodeController),
              _buildFormLabelAndField('Occupation', _occupationController),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFDE9A6),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => UserScheduleMeetingScreen(
                            animalData: widget.animalData,
                            currentUserId: widget.currentUserId,
                            collectedFormData: {
                              'fullName': _nameController.text.trim(),
                              'icPassport': _icController.text.trim(),
                              'phoneNumber': _phoneController.text.trim(),
                              'address': _addressController.text.trim(),
                              'postcode': _postcodeController.text.trim(),
                              'occupation': _occupationController.text.trim(),
                            },
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Upload', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.black87)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}


class UserScheduleMeetingScreen extends StatefulWidget {
  final Map<String, dynamic> animalData;
  final Map<String, String> collectedFormData;
  final String currentUserId;

  const UserScheduleMeetingScreen({super.key,
    required this.animalData,
    required this.collectedFormData, required this.currentUserId});

  @override
  State<UserScheduleMeetingScreen> createState() => _UserScheduleMeetingScreenState();
}

class _UserScheduleMeetingScreenState extends State<UserScheduleMeetingScreen> {
  DateTime _calendarDate = DateTime(2026, 1, 3);
  String _chosenTimeSlot = "10:00";

  final List<String> _slots = [
    "10:00", "10:30", "11:00", "11:30", "12:00",
    "12:30", "13:00", "13:30", "14:00", "14:30",
    "15:00", "15:30", "16:00", "16:30", "17:00",
    "17:30", "18:00", "18:30", "19:00", "19:30",
    "20:00", "20:30", "21:00", "21:30", "22:00"
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD2E7C4),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, iconTheme: const IconThemeData(color: Colors.black87)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Schedule\nA Meeting', style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900, color: Colors.white, height: 1.0)),
            const SizedBox(height: 20),
            const Text('Date', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 6),
            Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: CalendarDatePicker(
                  initialDate: _calendarDate,
                  firstDate: DateTime(2026, 1, 1),
                  lastDate: DateTime(2030, 12, 31),
                  onDateChanged: (d) => setState(() => _calendarDate = d),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Time', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5, crossAxisSpacing: 6, mainAxisSpacing: 6, childAspectRatio: 2.0,
              ),
              itemCount: _slots.length,
              itemBuilder: (context, idx) {
                final time = _slots[idx];
                final isSelected = _chosenTimeSlot == time;
                return InkWell(
                  onTap: () => setState(() => _chosenTimeSlot = time),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF1E2746) : Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(time, style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFDE9A6),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  try {
                    String dateStr = "${_calendarDate.year}-${_calendarDate.month.toString().padLeft(2, '0')}-${_calendarDate.day.toString().padLeft(2, '0')}";

                    await FirebaseFirestore.instance.collection('adoption_applications').add({
                      ...widget.collectedFormData,
                      'petId': widget.animalData['id'] ?? '',
                      'petName': widget.animalData['name'] ?? 'Unnamed',
                      'shelter': widget.animalData['shelter'] ?? 'Safe Haven',
                      'shelterId': widget.animalData['shelterId'],
                      'scheduledDate': dateStr,
                      'scheduledTime': _chosenTimeSlot,
                      'status': 'Pending',
                      'timestamp': FieldValue.serverTimestamp(),
                      'userId': widget.currentUserId,
                    });

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Application pinned to shelter hub successfully!'), backgroundColor: Colors.green),
                    );
                    Navigator.popUntil(context, (route) => route.isFirst);
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Submitting entry failed: $e')));
                  }
                },
                child: const Text('Confirm', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.black87)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}


class CampaignDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> campaignData;
  final String campaignId;

  const CampaignDetailsScreen({super.key, required this.campaignData, required this.campaignId});

  @override
  Widget build(BuildContext context) {
    final String title = campaignData['title'] ?? 'Rescue Fund';
    final String desc = campaignData['description'] ?? 'No description provided.';
    final String imageUrl = campaignData['imageUrl'] ?? '';

    final String qrUrl = campaignData['qrCodeUrl'] ??'';

    final double goalAmount = double.tryParse(campaignData['amount']?.toString() ?? '1000') ?? 1000.0;
    final double currentProgress = double.tryParse(campaignData['progress']?.toString() ?? '0') ?? 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: const Text('Campaign Details', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl.isNotEmpty)
              Image.network(imageUrl, width: double.infinity, height: 240, fit: BoxFit.cover)
            else
              Container(color: Colors.grey.shade100, width: double.infinity, height: 240, child: const Icon(Icons.image, size: 48, color: Colors.grey)),

            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 12),

                  const Divider(height: 32),
                  const Text('About this Campaign', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 8),
                  Text(desc, style: const TextStyle(fontSize: 15, color: Colors.grey, height: 1.5)),
                  const SizedBox(height: 40),

                  Center(
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD2E7C4),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DonationPaymentScreen(
                                campaignId: campaignId,
                                campaignTitle: title,
                                qrCodeUrl: qrUrl,
                              ),
                            ),
                          );
                        },
                        child: const Text(
                          'Make a Donation',
                          style: TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}


class DonationPaymentScreen extends StatefulWidget {
  final String campaignId;
  final String campaignTitle;
  final String qrCodeUrl;

  const DonationPaymentScreen({
    super.key,
    required this.campaignId,
    required this.campaignTitle,
    required this.qrCodeUrl,
  });

  @override
  State<DonationPaymentScreen> createState() => _DonationPaymentScreenState();
}

class _DonationPaymentScreenState extends State<DonationPaymentScreen> {
  XFile? _selectedReceipt;
  bool _isSubmitting = false;

  Future<void> _pickReceiptImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (img != null) {
      setState(() {
        _selectedReceipt = img;
      });
    }
  }

  Future<void> _submitReceipt() async {
    if (_selectedReceipt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload your payment receipt before confirming.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final bytes = await _selectedReceipt!.readAsBytes();
      final String base64Image = base64Encode(bytes);
      const String imgBbApiKey = "3f7f8b2d472a3af8f69e30995ba8371c";

      final response = await http.post(
        Uri.parse('https://api.imgbb.com/1/upload?key=$imgBbApiKey'),
        body: {'image': base64Image},
      );

      String receiptUrl = "";
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        receiptUrl = jsonResponse['data']['url'];
      } else {
        throw Exception("Receipt asset cloud sync breakdown error");
      }


      final user = FirebaseAuth.instance.currentUser;

      await FirebaseFirestore.instance.collection('donation_receipts').add({
        'fundraiserId': widget.campaignId,
        'campaignId': widget.campaignId,
        'campaignTitle': widget.campaignTitle,
        'title': widget.campaignTitle,
        'userId': user?.uid ?? 'anonymous_user',
        'userEmail': user?.email ?? 'anonymous@example.com',
        'donorName': user?.displayName ?? 'Anonymous Donor',
        'receiptUrl': receiptUrl,
        'imageUrl': receiptUrl,
        'status': 'Pending Verification',
        'amount': 10.0,
        'timestamp': FieldValue.serverTimestamp(),
      });


      await FirebaseFirestore.instance
          .collection('fundraising_events')
          .doc(widget.campaignId)
          .collection('receipts')
          .add({
        'userId': user?.uid ?? 'anonymous_user',
        'userEmail': user?.email ?? 'anonymous@example.com',
        'receiptUrl': receiptUrl,
        'imageUrl': receiptUrl,
        'status': 'Pending Verification',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt uploaded successfully! Shelter will verify soon.'), backgroundColor: Colors.green),
      );

      Navigator.pop(context);
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: const Text('Complete Donation', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
      ),
      body: _isSubmitting
          ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircularProgressIndicator(), SizedBox(height: 16), Text("Uploading receipt data...")]))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text('Scan QR Code to Pay', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 6),
            Text('Please transfer your contribution via the QR display below for: \n"${widget.campaignTitle}"', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Colors.black54)),
            const SizedBox(height: 20),

            Container(
              height: 240,
              width: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black12, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: widget.qrCodeUrl.isNotEmpty
                    ? Image.network(widget.qrCodeUrl, fit: BoxFit.cover)
                    : const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_2_rounded, size: 72, color: Colors.black38),
                    Text("No QR registered by shelter", style: TextStyle(fontSize: 11, color: Colors.black38)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 16),

            const Align(alignment: Alignment.centerLeft, child: Text('Upload Payment Receipt', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            const SizedBox(height: 10),

            InkWell(
              onTap: _pickReceiptImage,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12, style: BorderStyle.solid),
                  image: _selectedReceipt != null ? DecorationImage(image: FileImage(File(_selectedReceipt!.path)), fit: BoxFit.contain) : null,
                ),
                child: _selectedReceipt == null
                    ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_upload_outlined, size: 40, color: Colors.black38),
                    SizedBox(height: 6),
                    Text('Tap to choose receipt photo', style: TextStyle(color: Colors.black45, fontSize: 13)),
                  ],
                )
                    : null,
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E2746),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _submitReceipt,
                child: const Text('Submit Donation Record', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}