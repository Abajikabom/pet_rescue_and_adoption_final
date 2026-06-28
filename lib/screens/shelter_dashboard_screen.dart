import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'login_screen.dart';

class ShelterDashboardScreen extends StatefulWidget {
  final String shelterId;
  const ShelterDashboardScreen({super.key, required this.shelterId});

  @override
  State<ShelterDashboardScreen> createState() => _ShelterDashboardScreenState();
}

class _ShelterDashboardScreenState extends State<ShelterDashboardScreen> {

  void _showPetFormDialog({DocumentSnapshot? petDoc}) {
    final bool isEditing = petDoc != null;

    final TextEditingController nameController = TextEditingController(text: isEditing ? petDoc['name'] : '');
    final TextEditingController breedController = TextEditingController(text: isEditing ? petDoc['breed'] : '');
    final TextEditingController ageController = TextEditingController(text: isEditing ? petDoc['age'] : '');
    final TextEditingController detailsController = TextEditingController(text: isEditing ? petDoc['details'] : '');

    XFile? pickedImage;
    String existingImageUrl = isEditing ? petDoc['imageUrl'] : '';

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickImage() async {
              final ImagePicker picker = ImagePicker();
              final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
              if (image != null) setDialogState(() => pickedImage = image);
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
                    Text(isEditing ? 'Edit Pet Listing' : 'List Pet for Adoption', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    const Text('Pet Name', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    TextField(controller: nameController, decoration: InputDecoration(hintText: 'e.g., Buddy', filled: true, fillColor: const Color(0xFFEEEEEE), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 12),
                    const Text('Breed / Type', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    TextField(controller: breedController, decoration: InputDecoration(hintText: 'e.g., Golden Retriever', filled: true, fillColor: const Color(0xFFEEEEEE), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 12),
                    const Text('Age', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    TextField(controller: ageController, decoration: InputDecoration(hintText: 'e.g., 2 Years old', filled: true, fillColor: const Color(0xFFEEEEEE), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 12),
                    const Text('Pet Photo', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: pickImage,
                      child: Container(
                        height: 120, width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEEEEE),
                          borderRadius: BorderRadius.circular(10),
                          image: pickedImage != null
                              ? DecorationImage(image: FileImage(File(pickedImage!.path)), fit: BoxFit.cover)
                              : (existingImageUrl.isNotEmpty ? DecorationImage(image: NetworkImage(existingImageUrl), fit: BoxFit.cover) : null),
                        ),
                        child: (pickedImage == null && existingImageUrl.isEmpty) ? const Icon(Icons.camera_alt, color: Colors.black38) : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Description / Health Details', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    TextField(controller: detailsController, maxLines: 3, decoration: InputDecoration(hintText: 'Vaccinated, friendly, playful...', filled: true, fillColor: const Color(0xFFEEEEEE), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0084FF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                            onPressed: () async {
                              if (nameController.text.isEmpty || breedController.text.isEmpty) return;

                              showDialog(context: dialogContext, barrierDismissible: false, builder: (context) => const Center(child: CircularProgressIndicator()));

                              String finalImageUrl = existingImageUrl;
                              if (pickedImage != null) {
                                final bytes = await pickedImage!.readAsBytes();
                                final response = await http.post(
                                  Uri.parse('https://api.imgbb.com/1/upload?key=3f7f8b2d472a3af8f69e30995ba8371c'),
                                  body: {'image': base64Encode(bytes)},
                                );
                                if (response.statusCode == 200) finalImageUrl = json.decode(response.body)['data']['url'];
                              }

                              final Map<String, dynamic> petData = {
                                'name': nameController.text.trim(),
                                'breed': breedController.text.trim(),
                                'age': ageController.text.trim(),
                                'details': detailsController.text.trim(),
                                'imageUrl': finalImageUrl,
                              };

                              if (isEditing) {
                                await FirebaseFirestore.instance.collection('adoption_listings').doc(petDoc.id).update(petData);
                              } else {
                                petData['shelterId'] = widget.shelterId;
                                petData['timestamp'] = FieldValue.serverTimestamp();
                                await FirebaseFirestore.instance.collection('adoption_listings').add(petData);
                              }

                              if (!dialogContext.mounted) return;
                              Navigator.pop(dialogContext);
                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(isEditing ? 'Listing updated successfully!' : 'Listing published successfully!')),
                              );
                            },
                            child: Text(isEditing ? 'Save Changes' : 'Publish', style: const TextStyle(color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel'))),
                      ],
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showFundraiserFormDialog({DocumentSnapshot? eventDoc}) {
    final bool isEditing = eventDoc != null;

    final TextEditingController titleController = TextEditingController(text: isEditing ? eventDoc['title'] : '');
    final TextEditingController descriptionController = TextEditingController(text: isEditing ? eventDoc['description'] : '');
    final TextEditingController targetController = TextEditingController(text: isEditing ? eventDoc['targetAmount'].toString() : '');

    XFile? pickedBannerImage;
    XFile? pickedQrImage;
    String existingBannerUrl = isEditing ? eventDoc['imageUrl'] : '';
    String existingQrUrl = isEditing ? (eventDoc.data() as Map<String, dynamic>).containsKey('qrCodeUrl') ? eventDoc['qrCodeUrl'] : '' : '';

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickBanner() async {
              final ImagePicker picker = ImagePicker();
              final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
              if (image != null) setDialogState(() => pickedBannerImage = image);
            }

            Future<void> pickQrCode() async {
              final ImagePicker picker = ImagePicker();
              final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
              if (image != null) setDialogState(() => pickedQrImage = image);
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
                    Text(isEditing ? 'Edit Fundraising Event' : 'Create Fundraising Event', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    const Text('Campaign Title', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    TextField(controller: titleController, decoration: InputDecoration(hintText: 'e.g., Medical Fund for Stray Puppies', filled: true, fillColor: const Color(0xFFEEEEEE), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 12),
                    const Text('Target Goal Amount (RM)', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    TextField(controller: targetController, keyboardType: TextInputType.number, decoration: InputDecoration(hintText: 'e.g., 3500', filled: true, fillColor: const Color(0xFFEEEEEE), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 12),
                    const Text('Campaign Banner', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    ParagraphBannerBox(onTap: pickBanner, pickedImage: pickedBannerImage, existingUrl: existingBannerUrl),
                    const SizedBox(height: 12),
                    const Text('Receiving Payment QR Code', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    ParagraphQrBox(onTap: pickQrCode, pickedImage: pickedQrImage, existingUrl: existingQrUrl),
                    const SizedBox(height: 12),
                    const Text('Campaign Details / Purpose', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                    const SizedBox(height: 4),
                    TextField(controller: descriptionController, maxLines: 3, decoration: InputDecoration(hintText: 'Provide details about how donations help...', filled: true, fillColor: const Color(0xFFEEEEEE), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0084FF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                            onPressed: () async {
                              if (titleController.text.isEmpty || targetController.text.isEmpty) return;

                              showDialog(context: dialogContext, barrierDismissible: false, builder: (context) => const Center(child: CircularProgressIndicator()));

                              String finalBannerUrl = existingBannerUrl;
                              if (pickedBannerImage != null) {
                                final bytes = await pickedBannerImage!.readAsBytes();
                                final response = await http.post(Uri.parse('https://api.imgbb.com/1/upload?key=3f7f8b2d472a3af8f69e30995ba8371c'), body: {'image': base64Encode(bytes)});
                                if (response.statusCode == 200) finalBannerUrl = json.decode(response.body)['data']['url'];
                              }

                              String finalQrUrl = existingQrUrl;
                              if (pickedQrImage != null) {
                                final bytes = await pickedQrImage!.readAsBytes();
                                final response = await http.post(Uri.parse('https://api.imgbb.com/1/upload?key=3f7f8b2d472a3af8f69e30995ba8371c'), body: {'image': base64Encode(bytes)});
                                if (response.statusCode == 200) finalQrUrl = json.decode(response.body)['data']['url'];
                              }

                              final Map<String, dynamic> eventData = {
                                'title': titleController.text.trim(),
                                'description': descriptionController.text.trim(),
                                'targetAmount': double.tryParse(targetController.text.trim()) ?? 0.0,
                                'imageUrl': finalBannerUrl,
                                'qrCodeUrl': finalQrUrl,
                              };

                              if (isEditing) {
                                await FirebaseFirestore.instance.collection('fundraising_events').doc(eventDoc.id).update(eventData);
                              } else {
                                eventData['shelterId'] = widget.shelterId;
                                eventData['raisedAmount'] = 0.0;
                                eventData['timestamp'] = FieldValue.serverTimestamp();
                                await FirebaseFirestore.instance.collection('fundraising_events').add(eventData);
                              }

                              if (!dialogContext.mounted) return;
                              Navigator.pop(dialogContext);
                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(isEditing ? 'Campaign updated successfully!' : 'Campaign published successfully!')),
                              );
                            },
                            child: Text(isEditing ? 'Save Changes' : 'Publish', style: const TextStyle(color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel'))),
                      ],
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showReceiptsDialog(String fundraiserId, String campaignTitle) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Receipts: $campaignTitle', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('donation_receipts').where('fundraiserId', isEqualTo: fundraiserId).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final receipts = snapshot.data!.docs;

                if (receipts.isEmpty) return const Center(child: Text('No payment submissions recorded yet.', style: TextStyle(color: Colors.black38)));

                return ListView.builder(
                  itemCount: receipts.length,
                  itemBuilder: (context, index) {
                    final rDoc = receipts[index];
                    final double amount = (rDoc['amount'] ?? 0.0).toDouble();
                    final String status = rDoc['status'] ?? 'Pending';

                    return Card(
                      color: const Color(0xFFF8F9FA), margin: const EdgeInsets.symmetric(vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(status, style: TextStyle(color: status == 'Approved' ? Colors.green : (status == 'Declined' ? Colors.red : Colors.orange), fontWeight: FontWeight.bold, fontSize: 12)),
                            const SizedBox(height: 8),
                            if (rDoc['receiptUrl'] != "") ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(rDoc['receiptUrl'], height: 160, width: double.infinity, fit: BoxFit.cover)),
                            if (status == 'Pending') ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, padding: EdgeInsets.zero),
                                      onPressed: () async {
                                        await FirebaseFirestore.instance.collection('donation_receipts').doc(rDoc.id).update({'status': 'Approved'});
                                        await FirebaseFirestore.instance.collection('fundraising_events').doc(fundraiserId).update({'raisedAmount': FieldValue.increment(amount)});
                                      },
                                      child: const Text('Approve', style: TextStyle(color: Colors.white, fontSize: 12)),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, padding: EdgeInsets.zero),
                                      onPressed: () async {
                                        await FirebaseFirestore.instance.collection('donation_receipts').doc(rDoc.id).update({'status': 'Declined'});
                                      },
                                      child: const Text('Decline', style: TextStyle(color: Colors.white, fontSize: 12)),
                                    ),
                                  ),
                                ],
                              )
                            ]
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        );
      },
    );
  }

  void _confirmDeleteListing(String collection, String docId, String itemName) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Remove Permanently?'),
          content: Text('Are you sure you want to remove "$itemName" permanently?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.black54))),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await FirebaseFirestore.instance.collection(collection).doc(docId).delete();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Removed successfully'), backgroundColor: Colors.redAccent));
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateApplicationStatus(String docId, String status) async {
    await FirebaseFirestore.instance.collection('adoption_applications').doc(docId).update({'status': status});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Application marked as $status'), backgroundColor: status == 'Accepted' ? Colors.green : Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    const Color brandGreen = Color(0xFFD2E7C4);
    final String currentShelterUid = widget.shelterId;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFEEEEEE),
        appBar: AppBar(
          backgroundColor: brandGreen,
          title: const Text('Shelter Hub Central', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () {
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
              },
            )
          ],
          bottom: const TabBar(
            labelColor: Colors.white, unselectedLabelColor: Colors.white60, indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.pets), text: 'My Listings'),
              Tab(icon: Icon(Icons.assignment_ind), text: 'Adoption Requests'),
              Tab(icon: Icon(Icons.volunteer_activism), text: 'Fundraising'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(20), color: Colors.white,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Active Adoption Listings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Manage pets currently up for adoption', style: TextStyle(color: Colors.black38, fontSize: 12)),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showPetFormDialog(),
                        icon: const Icon(Icons.add, size: 18, color: Colors.white),
                        label: const Text('Add Pet', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0084FF)),
                      )
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('adoption_listings').where('shelterId', isEqualTo: currentShelterUid).snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                      final docs = snapshot.data!.docs;

                      if (docs.isEmpty) return const Center(child: Text('No pets listed yet. Click "Add Pet" to begin!', style: TextStyle(color: Colors.black38)));

                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.78),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final pet = docs[index];
                          return Card(
                            color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.grey[200], borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                          image: pet['imageUrl'] != "" ? DecorationImage(image: NetworkImage(pet['imageUrl']), fit: BoxFit.cover) : null,
                                        ),
                                        child: pet['imageUrl'] == "" ? const Center(child: Icon(Icons.pets, color: Colors.black26)) : null,
                                      ),
                                      Positioned(
                                        top: 4, right: 4,
                                        child: CircleAvatar(
                                          backgroundColor: Colors.white.withOpacity(0.8), radius: 16,
                                          child: PopupMenuButton<String>(
                                            padding: EdgeInsets.zero, icon: const Icon(Icons.more_vert, size: 18, color: Colors.black87),
                                            onSelected: (value) {
                                              if (value == 'edit') _showPetFormDialog(petDoc: pet);
                                              if (value == 'delete') _confirmDeleteListing('adoption_listings', pet.id, pet['name']);
                                            },
                                            itemBuilder: (BuildContext context) => [
                                              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16, color: Colors.grey), SizedBox(width: 8), Text('Edit Details')])),
                                              const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 16, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                                            ],
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(pet['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text(pet['breed'], style: const TextStyle(color: Colors.black54, fontSize: 13)),
                                      Text(pet['age'], style: const TextStyle(color: Colors.black38, fontSize: 11)),
                                    ],
                                  ),
                                )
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

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('adoption_applications').where('shelterId', isEqualTo: currentShelterUid).orderBy('timestamp', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final requests = snapshot.data!.docs;
                if (requests.isEmpty) return const Center(child: Text('No adoption applications received yet.', style: TextStyle(color: Colors.black38)));

                return ListView.builder(
                  padding: const EdgeInsets.all(16), itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final doc = requests[index];
                    final appData = doc.data() as Map<String, dynamic>;
                    final String status = appData['status'] ?? 'Pending';
                    Color badgeColor = status == 'Accepted' ? Colors.green : (status == 'Denied' ? Colors.red : Colors.orange);

                    return Card(
                      color: Colors.white, margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(children: [const Icon(Icons.pets, size: 20, color: Colors.black54), const SizedBox(width: 6), Text("Request to adopt: ${appData['petName'] ?? 'Unnamed'}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))]),
                                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: badgeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text(status, style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 12))),
                              ],
                            ),
                            const Divider(height: 24, color: Colors.black12),
                            const Text("APPLICANT DETAILS", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black38)),
                            const SizedBox(height: 6),
                            Text("Name: ${appData['fullName'] ?? 'N/A'}", style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text("Phone: ${appData['phoneNumber'] ?? 'N/A'}", style: const TextStyle(color: Colors.black54, fontSize: 13)),
                            Text("Address: ${appData['address'] ?? 'N/A'}, ${appData['postcode'] ?? ''}", style: const TextStyle(color: Colors.black54, fontSize: 13)),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black12, width: 0.5)),
                              child: Row(children: [const Icon(Icons.calendar_month, color: Color(0xFF0084FF), size: 20), const SizedBox(width: 8), Expanded(child: Text("Proposed Interview Meeting:\n${appData['scheduledDate'] ?? 'Date TBD'} @ ${appData['scheduledTime'] ?? 'Time TBD'}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)))]),
                            ),
                            if (status == 'Pending') ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), onPressed: () => _updateApplicationStatus(doc.id, 'Accepted'), icon: const Icon(Icons.check, color: Colors.white, size: 16), label: const Text('Accept', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
                                  const SizedBox(width: 10),
                                  Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), onPressed: () => _updateApplicationStatus(doc.id, 'Denied'), icon: const Icon(Icons.close, color: Colors.red, size: 16), label: const Text('Deny', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)))),
                                ],
                              )
                            ]
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(20), color: Colors.white,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Active Fundraising Events', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Track donations and launch rescue funds', style: TextStyle(color: Colors.black38, fontSize: 12)),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showFundraiserFormDialog(),
                        icon: const Icon(Icons.add, size: 18, color: Colors.white),
                        label: const Text('New Fund', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E2746)),
                      )
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('fundraising_events').where('shelterId', isEqualTo: currentShelterUid).snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                      final docs = snapshot.data!.docs;
                      if (docs.isEmpty) return const Center(child: Text('No crowdfunding events launched yet.', style: TextStyle(color: Colors.black38)));

                      return ListView.builder(
                        padding: const EdgeInsets.all(16), itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final event = docs[index];
                          return Card(
                            color: Colors.white, margin: const EdgeInsets.only(bottom: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (event['imageUrl'] != "") ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(16)), child: Image.network(event['imageUrl'], height: 140, width: double.infinity, fit: BoxFit.cover)),
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(child: Text(event['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                          IconButton(icon: const Icon(Icons.receipt_long, color: Colors.blue), onPressed: () => _showReceiptsDialog(event.id, event['title'])),
                                          IconButton(icon: const Icon(Icons.edit_note, color: Colors.black54), onPressed: () => _showFundraiserFormDialog(eventDoc: event)),
                                          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _confirmDeleteListing('fundraising_events', event.id, event['title'])),
                                        ],
                                      ),
                                      Text(event['description'] ?? '', style: const TextStyle(color: Colors.black54, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 12),
                                    ],
                                  ),
                                )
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
          ],
        ),
      ),
    );
  }
}

class ParagraphBannerBox extends StatelessWidget {
  final VoidCallback onTap; final XFile? pickedImage; final String existingUrl;
  const ParagraphBannerBox({super.key, required this.onTap, required this.pickedImage, required this.existingUrl});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 110, width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFEEEEEE), borderRadius: BorderRadius.circular(10),
          image: pickedImage != null ? DecorationImage(image: FileImage(File(pickedImage!.path)), fit: BoxFit.cover) : (existingUrl.isNotEmpty ? DecorationImage(image: NetworkImage(existingUrl), fit: BoxFit.cover) : null),
        ),
        child: (pickedImage == null && existingUrl.isEmpty) ? const Icon(Icons.add_a_photo, color: Colors.black38) : null,
      ),
    );
  }
}

class ParagraphQrBox extends StatelessWidget {
  final VoidCallback onTap; final XFile? pickedImage; final String existingUrl;
  const ParagraphQrBox({super.key, required this.onTap, required this.pickedImage, required this.existingUrl});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 110, width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFEEEEEE), borderRadius: BorderRadius.circular(10),
          image: pickedImage != null ? DecorationImage(image: FileImage(File(pickedImage!.path)), fit: BoxFit.cover) : (existingUrl.isNotEmpty ? DecorationImage(image: NetworkImage(existingUrl), fit: BoxFit.cover) : null),
        ),
        child: (pickedImage == null && existingUrl.isEmpty) ? const Icon(Icons.qr_code_2, color: Colors.black38, size: 32) : null,
      ),
    );
  }
}