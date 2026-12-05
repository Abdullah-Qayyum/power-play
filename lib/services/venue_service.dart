import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:firebase_storage/firebase_storage.dart';
import '../models/venue_model.dart';
import '../utils/constants.dart';

class VenueService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Upload Venue Image
  Future<String> uploadVenueImage(File imageFile) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'You must be logged in to upload images';
      }

      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference ref = _storage
          .ref()
          .child('venue_images')
          .child(currentUser.uid)
          .child(fileName);

      final UploadTask uploadTask = ref.putFile(imageFile);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      throw 'Failed to upload image: $e';
    }
  }

  // Add Venue (with owner tracking)
  Future<String> addVenue({
    required String name,
    required String address,
    required String city,
    required String gameType,
    required double price,
    required List<String> amenities,
    required List<String> timeSlots,
    required String description,
    String? startTime,
    String? endTime,
    String? imageUrl,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'You must be logged in to add a venue';
      }

      final venue = Venue(
        id: '', // Will be set by Firestore
        ownerId: currentUser.uid,
        name: name,
        address: address,
        city: city,
        gameType: gameType,
        price: price,
        amenities: amenities,
        timeSlots: timeSlots,
        description: description,
        startTime: startTime,
        endTime: endTime,
        imageUrl: imageUrl,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection(Collections.venues)
          .add(venue.toFirestore());

      return docRef.id;
    } catch (e) {
      throw 'Failed to add venue: $e';
    }
  }

  // Get all active venues with strict filtering (for home/search)
  Stream<List<Venue>> getVenues() {
    return _firestore
        .collection(Collections.venues)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final venues = snapshot.docs
          .map((doc) => Venue.fromFirestore(doc))
          .where((v) =>
              v.isVerified &&
              v.imageUrl != null && v.imageUrl!.isNotEmpty &&
              v.address.isNotEmpty &&
              v.price > 0)
          .toList();
      venues.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return venues;
    });
  }

  // Get all active venues without strict filtering
  Stream<List<Venue>> getAllVenues() {
    return _firestore
        .collection(Collections.venues)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final venues = snapshot.docs
          .map((doc) => Venue.fromFirestore(doc))
          .where((v) => v.isVerified)
          .toList();
      venues.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return venues;
    });
  }

  // Get specific venues by ID list
  Stream<List<Venue>> getVenuesByIds(List<String> ids) {
    if (ids.isEmpty) return Stream.value([]);
    
    // Firestore has a limit of 10 for 'whereIn' queries.
    // If more than 10 favorites, we might need to fetch all and filter or chunk.
    // For now, let's fetch all active venues and filter in stream.
    return getAllVenues().map((venues) => 
      venues.where((v) => ids.contains(v.id)).toList()
    );
  }

  // Get venues by owner
  Stream<List<Venue>> getVenuesByOwner(String ownerId) {
    return _firestore
        .collection(Collections.venues)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
      final venues =
          snapshot.docs.map((doc) => Venue.fromFirestore(doc)).toList();
      // Local sorting
      venues.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return venues;
    });
  }

  // Get venues by game type
  Stream<List<Venue>> getVenuesByGameType(String gameType) {
    return _firestore
        .collection(Collections.venues)
        .where('gameType', isEqualTo: gameType)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final venues =
          snapshot.docs.map((doc) => Venue.fromFirestore(doc))
          .where((v) => v.isVerified)
          .toList();
      // Local sorting
      venues.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return venues;
    });
  }

  // Get venues by city
  Stream<List<Venue>> getVenuesByCity(String city) {
    return _firestore
        .collection(Collections.venues)
        .where('city', isEqualTo: city)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final venues =
          snapshot.docs.map((doc) => Venue.fromFirestore(doc))
          .where((v) => v.isVerified)
          .toList();
      // Local sorting
      venues.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return venues;
    });
  }

  // Get single venue by ID
  Future<Venue?> getVenueById(String venueId) async {
    try {
      final doc =
          await _firestore.collection(Collections.venues).doc(venueId).get();

      if (doc.exists) {
        return Venue.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get venue: $e';
    }
  }

  // Update venue
  Future<void> updateVenue(String venueId, Map<String, dynamic> updates) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'You must be logged in to update a venue';
      }

      // Verify ownership
      final venue = await getVenueById(venueId);
      if (venue == null) {
        throw 'Venue not found';
      }

      if (venue.ownerId != currentUser.uid) {
        throw 'You do not have permission to update this venue';
      }

      updates['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore
          .collection(Collections.venues)
          .doc(venueId)
          .update(updates);
    } catch (e) {
      throw 'Failed to update venue: $e';
    }
  }

  // Delete venue (soft delete - set isActive to false)
  Future<void> deleteVenue(String venueId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'You must be logged in to delete a venue';
      }

      // Verify ownership
      final venue = await getVenueById(venueId);
      if (venue == null) {
        throw 'Venue not found';
      }

      if (venue.ownerId != currentUser.uid) {
        throw 'You do not have permission to delete this venue';
      }

      await _firestore.collection(Collections.venues).doc(venueId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to delete venue: $e';
    }
  }

  // Search venues by name
  Future<List<Venue>> searchVenues(String query) async {
    try {
      final snapshot = await _firestore
          .collection(Collections.venues)
          .where('isActive', isEqualTo: true)
          .get();

      final venues = snapshot.docs
          .map((doc) => Venue.fromFirestore(doc))
          .where((venue) =>
              venue.isVerified &&
              (venue.name.toLowerCase().contains(query.toLowerCase()) ||
              venue.city.toLowerCase().contains(query.toLowerCase()) ||
              venue.gameType.toLowerCase().contains(query.toLowerCase())) &&
              venue.imageUrl != null && venue.imageUrl!.isNotEmpty &&
              venue.address.isNotEmpty &&
              venue.price > 0)
          .toList();

      return venues;
    } catch (e) {
      throw 'Failed to search venues: $e';
    }
  }

  // Update venue rating
  Future<void> updateVenueRating(String venueId, double rating) async {
    try {
      await _firestore.collection(Collections.venues).doc(venueId).update({
        'rating': rating,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to update rating: $e';
    }
  }

  // Increment booking count
  Future<void> incrementBookingCount(String venueId) async {
    try {
      await _firestore.collection(Collections.venues).doc(venueId).update({
        'totalBookings': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to update booking count: $e';
    }
  }
}
