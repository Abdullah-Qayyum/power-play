import 'package:flutter/material.dart';
import 'utils/constants.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Terms and Conditions',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Terms and Conditions for PowerPlay',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Last Updated: January 02, 2026',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            SizedBox(height: 24),
            TermsSection(
              title: '1. Agreement to Terms',
              content: 'By using PowerPlay, you agree to be bound by these Terms and Conditions. If you do not agree, please do not use the app.',
            ),
            TermsSection(
              title: '2. User Accounts',
              content: 'You are responsible for maintaining the confidentiality of your account and password. You agree to accept responsibility for all activities that occur under your account.',
            ),
            TermsSection(
              title: '3. Booking and Payments',
              content: 'All bookings are subject to availability. Payments must be made through the approved payment methods provided in the app. Cancellation policies vary by venue.',
            ),
            TermsSection(
              title: '4. Venue Rules',
              content: 'Users must follow the specific rules and regulations of each venue. Misconduct or damage to venue property may lead to account suspension.',
            ),
            TermsSection(
              title: '5. Limitation of Liability',
              content: 'PowerPlay is not liable for any injuries, losses, or damages occurring at the venues booked through the platform.',
            ),
            TermsSection(
              title: '6. Changes to Terms',
              content: 'We reserve the right to modify these terms at any time. Your continued use of the app after changes indicates your acceptance of the new terms.',
            ),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class TermsSection extends StatelessWidget {
  final String title;
  final String content;

  const TermsSection({super.key, required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              color: Colors.grey[300],
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
