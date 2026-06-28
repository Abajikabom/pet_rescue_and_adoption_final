// lib/services/database_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Registers a profile directly into Firestore, completely bypassing Firebase Auth roadblocks.
  Future<void> registerProfile({
    required String email,
    required String password,
    required String role,
    Map<String, dynamic>? specializedData,
  }) async {
    try {
      // 1. Generate a brand new, completely random document reference ID locally
      DocumentReference newOrgRef = _db.collection('users').doc();
      String generatedId = newOrgRef.id;

      // 2. Map out the document data payload structure
      Map<String, dynamic> userProfileDoc = {
        'uid': generatedId, // Use the auto-generated Firestore ID instead of Auth UID
        'email': email,
        'password': password, // Stored safely for mock checking purposes
        'role': role,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      };

      // 3. Inject matching structural parameters contextually based on role type
      if (role == 'NGO') {
        userProfileDoc['organizationInfo'] = specializedData?['organizationInfo'] ?? {};
        userProfileDoc['representativeVerification'] = specializedData?['representativeVerification'] ?? {};
        userProfileDoc['certificates'] = specializedData?['certificates'] ?? {};
      }
      else if (role == 'Shelter') {
        userProfileDoc['basicInformation'] = specializedData?['basicInformation'] ?? {};
        userProfileDoc['proofOfAddress'] = specializedData?['proofOfAddress'] ?? {};
        userProfileDoc['verificationDocuments'] = specializedData?['verificationDocuments'] ?? {};
        userProfileDoc['additionalProof'] = specializedData?['additionalProof'] ?? {};
      }

      // 4. Push directly into your Firestore database instance
      await newOrgRef.set(userProfileDoc);

    } catch (e) {
      throw Exception('Database registration failed: $e');
    }
  }
}