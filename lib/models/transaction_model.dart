import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionStatus { paid, refunded, pending, failed }

class TransactionRecord {
  final String id;
  final String bookingId;
  final String userId;
  final String ownerId;
  final double amount;
  final TransactionStatus status;
  final String paymentMethod;
  final DateTime timestamp;

  TransactionRecord({
    required this.id,
    required this.bookingId,
    required this.userId,
    required this.ownerId,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    required this.timestamp,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'bookingId': bookingId,
      'userId': userId,
      'ownerId': ownerId,
      'amount': amount,
      'status': status.name,
      'paymentMethod': paymentMethod,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory TransactionRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TransactionRecord(
      id: doc.id,
      bookingId: data['bookingId'] ?? '',
      userId: data['userId'] ?? '',
      ownerId: data['ownerId'] ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => TransactionStatus.pending,
      ),
      paymentMethod: data['paymentMethod'] ?? 'Unknown',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
