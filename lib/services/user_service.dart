import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get user by ID
  Future<User?> getUserById(String uid) async {
    try {
      final doc =
          await _firestore.collection(Collections.users).doc(uid).get();

      if (doc.exists) {
        return User.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get user: $e';
    }
  }

  // Get user stream
  Stream<User?> getUserStream(String uid) {
    return _firestore
        .collection(Collections.users)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? User.fromFirestore(doc) : null);
  }

  // Update user profile
  Future<void> updateUserProfile(
    String uid,
    Map<String, dynamic> updates,
  ) async {
    try {
      updates['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection(Collections.users).doc(uid).update(updates);
    } catch (e) {
      throw 'Failed to update profile: $e';
    }
  }

  // Update user name
  Future<void> updateUserName(String uid, String name) async {
    try {
      await _firestore.collection(Collections.users).doc(uid).update({
        'name': name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to update name: $e';
    }
  }

  // Update user phone
  Future<void> updateUserPhone(String uid, String phone) async {
    try {
      await _firestore.collection(Collections.users).doc(uid).update({
        'phoneNumber': phone,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to update phone: $e';
    }
  }

  // Update profile image
  Future<void> updateProfileImage(String uid, String imageUrl) async {
    try {
      await _firestore.collection(Collections.users).doc(uid).update({
        'profileImageUrl': imageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to update profile image: $e';
    }
  }

  // Update email verification status
  Future<void> updateEmailVerificationStatus(String uid, bool isVerified) async {
    try {
      await _firestore.collection(Collections.users).doc(uid).update({
        'isEmailVerified': isVerified,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to update verification status: $e';
    }
  }

  // Get all users (admin only)
  Future<List<User>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection(Collections.users).get();

      final users =
          snapshot.docs.map((doc) => User.fromFirestore(doc)).toList();
      users.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return users;
    } catch (e) {
      throw 'Failed to get users: $e';
    }
  }

  // Get users by role
  Future<List<User>> getUsersByRole(String role) async {
    try {
      final snapshot = await _firestore
          .collection(Collections.users)
          .where('role', isEqualTo: role)
          .get();

      final users =
          snapshot.docs.map((doc) => User.fromFirestore(doc)).toList();
      users.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return users;
    } catch (e) {
      throw 'Failed to get users by role: $e';
    }
  }

  // Search users by name or email
  Future<List<User>> searchUsers(String query) async {
    try {
      final snapshot = await _firestore.collection(Collections.users).get();

      final users = snapshot.docs
          .map((doc) => User.fromFirestore(doc))
          .where((user) =>
              user.name.toLowerCase().contains(query.toLowerCase()) ||
              user.email.toLowerCase().contains(query.toLowerCase()))
          .toList();

      return users;
    } catch (e) {
      throw 'Failed to search users: $e';
    }
  }

  // Toggle favorite venue
  Future<void> toggleFavorite(String uid, String venueId) async {
    try {
      final userDoc = _firestore.collection(Collections.users).doc(uid);
      final doc = await userDoc.get();

      if (doc.exists) {
        final List<String> favorites =
            List<String>.from(doc.data()?['favorites'] ?? []);

        if (favorites.contains(venueId)) {
          favorites.remove(venueId);
        } else {
          favorites.add(venueId);
        }

        await userDoc.update({
          'favorites': favorites,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      throw 'Failed to toggle favorite: $e';
    }
  }

  // Delete user data (called when account is deleted)
  Future<void> deleteUserData(String uid) async {
    try {
      await _firestore.collection(Collections.users).doc(uid).delete();
    } catch (e) {
      throw 'Failed to delete user data: $e';
    }
  }
}
