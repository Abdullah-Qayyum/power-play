import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'splash_screen.dart';
import 'auth_wrapper.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize Firebase with the options we just configured
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. IMPORTANT: Uncomment the line below, run the app ONCE, then comment it back out.
  // This clears any "Internal Error" sessions stuck in your local cache.
  // await auth.FirebaseAuth.instance.signOut();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Power Play',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFF0B1221),
      ),
      // PowerPlaySplashScreen is the entry point
      initialRoute: '/',
      routes: {
        '/': (context) => const PowerPlaySplashScreen(),
        '/auth': (context) => const AuthWrapper(),
      },
    );
  }
}
