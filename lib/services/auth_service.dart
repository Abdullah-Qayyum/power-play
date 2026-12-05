import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class AuthService {
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current Firebase user
  auth.User? get currentFirebaseUser => _auth.currentUser;

  // Get auth state stream
  Stream<auth.User?> get authStateChanges => _auth.authStateChanges();

  // Get current user data
  Future<User?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    try {
      final doc = await _firestore
          .collection(Collections.users)
          .doc(firebaseUser.uid)
          .get();

      if (doc.exists) {
        return User.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get user data: $e';
    }
  }

  // Sign Up with Email Verification
  Future<User> signUp({
    required String email,
    required String password,
    required String name,
    String role = UserRoles.user,
  }) async {
    try {
      // Create user in Firebase Auth
      auth.UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user == null) {
        throw 'Failed to create user';
      }

      // Send email verification
      await result.user!.sendEmailVerification();

      // Create user document in Firestore
      final user = User(
        uid: result.user!.uid,
        name: name,
        email: email,
        role: role,
        isEmailVerified: false,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection(Collections.users)
          .doc(user.uid)
          .set(user.toFirestore());

      return user;
    } on auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'weak-password':
          throw 'The password is too weak';
        case 'email-already-in-use':
          throw 'An account already exists with this email';
        case 'invalid-email':
          throw 'Invalid email address';
        default:
          throw e.message ?? 'An error occurred during sign up';
      }
    } catch (e) {
      throw 'An error occurred: $e';
    }
  }

  // Sign In
  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    try {
      auth.UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user == null) {
        throw 'Failed to sign in';
      }

      // Get user data from Firestore
      final doc = await _firestore
          .collection(Collections.users)
          .doc(result.user!.uid)
          .get();

      if (!doc.exists) {
        throw 'User data not found';
      }

      // Update email verification status
      if (result.user!.emailVerified) {
        await _firestore
            .collection(Collections.users)
            .doc(result.user!.uid)
            .update({'isEmailVerified': true});
      }

      return User.fromFirestore(doc);
    } on auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          throw 'No account found with this email';
        case 'wrong-password':
          throw 'Incorrect password';
        case 'invalid-email':
          throw 'Invalid email address';
        case 'user-disabled':
          throw 'This account has been disabled';
        default:
          throw e.message ?? 'An error occurred during sign in';
      }
    } catch (e) {
      throw 'An error occurred: $e';
    }
  }

  // Send Email Verification
  Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw 'No user logged in';
      }

      if (user.emailVerified) {
        throw 'Email is already verified';
      }

      await user.sendEmailVerification();
    } catch (e) {
      throw 'Failed to send verification email: $e';
    }
  }

  // Check if email is verified
  Future<bool> isEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    await user.reload();
    final isVerified = user.emailVerified;

    if (isVerified) {
      // Sync verification status to Firestore
      try {
        await _firestore
            .collection(Collections.users)
            .doc(user.uid)
            .update({
          'isEmailVerified': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        // Handle error
      }
    }

    return isVerified;
  }

  // Reload user to get latest email verification status
  Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }

  // Sync email verification status to Firestore (fire-and-forget but logged)
  void syncEmailVerificationToFirestore(String uid) {
    _firestore.collection(Collections.users).doc(uid).update({
      'isEmailVerified': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }).then((_) {
      // Success
    }).catchError((e) {
      // Error
    });
  }

  // Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          throw 'No account found with this email';
        case 'invalid-email':
          throw 'Invalid email address';
        default:
          throw e.message ?? 'Failed to send password reset email';
      }
    } catch (e) {
      throw 'An error occurred: $e';
    }
  }

  // Update user role
  Future<void> updateUserRole(String uid, String role) async {
    try {
      final userRef = _firestore.collection(Collections.users).doc(uid);
      final doc = await userRef.get();

      if (doc.exists) {
        await userRef.update({
          'role': role,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // If user document doesn't exist, create it using current auth data
        final currentUser = _auth.currentUser;
        if (currentUser != null && currentUser.uid == uid) {
          final user = User(
            uid: uid,
            name: currentUser.displayName ?? 'User',
            email: currentUser.email ?? '',
            role: role,
            isEmailVerified: currentUser.emailVerified,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          
          await userRef.set(user.toFirestore());
        } else {
          throw 'User document not found and cannot be created';
        }
      }
    } catch (e) {
      throw 'Failed to update user role: $e';
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String uid,
    String? name,
    String? phoneNumber,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null) updates['name'] = name;
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;

      await _firestore.collection(Collections.users).doc(uid).update(updates);
      
      // Also update Auth profile name if changed
      if (name != null) {
        await _auth.currentUser?.updateDisplayName(name);
      }
    } catch (e) {
      throw 'Failed to update profile: $e';
    }
  }

  // Sign Out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw 'Failed to sign out: $e';
    }
  }

  // Delete Account
  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'No user logged in';

      // Delete user document from Firestore
      await _firestore.collection(Collections.users).doc(user.uid).delete();

      // Delete Firebase Auth account
      await user.delete();
    } catch (e) {
      throw 'Failed to delete account: $e';
    }
  }
}
