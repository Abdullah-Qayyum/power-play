import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:intl/intl.dart';
import 'models/transaction_model.dart';
import 'utils/constants.dart';
import 'widgets/empty_state_widget.dart';

class TransactionHistoryScreen extends StatelessWidget {
  final bool isOwner;

  const TransactionHistoryScreen({super.key, this.isOwner = false});

  @override
  Widget build(BuildContext context) {
    final user = auth.FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Please log in')));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isOwner ? 'Earnings History' : 'Payment History',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .where(isOwner ? 'ownerId' : 'userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
          }

          final transactions = snapshot.data?.docs
                  .map((doc) => TransactionRecord.fromFirestore(doc))
                  .toList() ?? [];
          
          // Sort locally to avoid needing a Firestore composite index
          transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          if (transactions.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.history,
              title: 'No Transactions',
              message: 'Your financial history will appear here.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: transactions.length,
            itemBuilder: (context, index) {
              final tx = transactions[index];
              final isRefunded = tx.status == TransactionStatus.refunded;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceLight),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (isRefunded ? AppColors.error : AppColors.success).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isRefunded ? Icons.undo : (isOwner ? Icons.call_received : Icons.call_made),
                        color: isRefunded ? AppColors.error : AppColors.success,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.paymentMethod,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd MMM yyyy, hh:mm a').format(tx.timestamp),
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${isOwner ? "+" : "-"}${tx.amount.toInt()}',
                          style: TextStyle(
                            color: isRefunded ? AppColors.textSecondary : (isOwner ? AppColors.success : Colors.white),
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            decoration: isRefunded ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tx.status.name.toUpperCase(),
                          style: TextStyle(
                            color: isRefunded ? AppColors.error : AppColors.success,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
