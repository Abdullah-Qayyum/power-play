import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'welcome_screen.dart';
import 'email_verification_screen.dart';
import 'user_home_screen.dart';
import 'venue_owner_dashboard_screen.dart';
import 'services/auth_service.dart';
import 'models/user_model.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  Future<User?>? _userFuture;
  String? _lastUid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<auth.User?>(
      stream: auth.FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0B1221),
            body: Center(child: CircularProgressIndicator(color: Color(0xFF3B82F6))),
          );
        }
        final firebaseUser = snapshot.data;

        if (firebaseUser == null) {
          _userFuture = null;
          _lastUid = null;
          return const WelcomeScreen();
        }

        // Handle unverified email immediately
        if (!firebaseUser.emailVerified) {
          return const EmailVerificationScreen();
        }

        // Cache the future so we don't refetch on every stream change unless UID changes
        if (_userFuture == null || _lastUid != firebaseUser.uid) {
          _lastUid = firebaseUser.uid;
          _userFuture = AuthService().getCurrentUser();
        }

        return FutureBuilder<User?>(
          future: _userFuture,
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: Color(0xFF0B1221),
                body: Center(child: CircularProgressIndicator(color: Color(0xFF3B82F6))),
              );
            }

            if (userSnapshot.hasError) {
              return Scaffold(
                backgroundColor: const Color(0xFF0B1221),
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading profile',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() { _userFuture = null; }),
                        child: const Text('Retry', style: TextStyle(color: Color(0xFF3B82F6))),
                      ),
                    ],
                  ),
                ),
              );
            }

            final user = userSnapshot.data;

            if (user == null) {
              // This is catastrophic: signed in but no Firestore document
              return Scaffold(
                backgroundColor: const Color(0xFF0B1221),
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_off_outlined, color: Colors.orange, size: 48),
                      const SizedBox(height: 16),
                      const Text(
                        'Profile data not found',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          'Your account exists but your profile data is missing. Please try signing out and back in.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => auth.FirebaseAuth.instance.signOut(),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)),
                        child: const Text('Sign Out', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              );
            }

            switch (user.role) {
              case 'owner':
              case 'admin':
                return const VenueOwnerDashboardScreen();
              case 'user':
              default:
                return const UserHomeScreen();
            }
          },
        );
      },
    );
  }
}
