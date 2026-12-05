import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/venue_model.dart';
import '../utils/constants.dart';

class VerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Upload a document to Firebase Storage
  Future<String> uploadDocument({
    required File file,
    required String venueId,
    required String documentType,
  }) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_$documentType.jpg';
      final Reference ref = _storage
          .ref()
          .child('verification_documents')
          .child(venueId)
          .child(fileName);

      final UploadTask uploadTask = ref.putFile(file);
      final TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to upload document: $e';
    }
  }

  // Submit a verification request
  Future<void> submitVerificationRequest({
    required String venueId,
    required List<String> documentUrls,
  }) async {
    try {
      await _firestore.collection(Collections.venues).doc(venueId).update({
        'verificationStatus': VerificationStatus.pending.name,
        'verificationDocuments': documentUrls,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to submit verification request: $e';
    }
  }

  // Get all pending verification requests (for Admins)
  Stream<List<Venue>> getPendingVerificationRequests() {
    return _firestore
        .collection(Collections.venues)
        .where('verificationStatus', isEqualTo: VerificationStatus.pending.name)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Venue.fromFirestore(doc)).toList();
    });
  }

  // Approve or Reject a verification request
  Future<void> updateVerificationStatus({
    required String venueId,
    required VerificationStatus status,
    String? adminNotes,
  }) async {
    try {
      final updates = <String, dynamic>{
        'verificationStatus': status.name,
        'isVerified': status == VerificationStatus.approved,
        'verificationDate': status == VerificationStatus.approved 
            ? FieldValue.serverTimestamp() 
            : null,
        'adminNotes': adminNotes,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection(Collections.venues).doc(venueId).update(updates);
    } catch (e) {
      throw 'Failed to update verification status: $e';
    }
  }
}
