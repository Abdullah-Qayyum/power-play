import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus {
  pending,
  confirmed,
  cancelled,
  completed,
}

enum RefundStatus {
  none,
  pending,
  processed,
  failed,
}

class Booking {
  final String id;
  final String userId;
  final String venueId;
  final String venueName;
  final String gameType;
  final DateTime bookingDate;
  final String timeSlot;
  final BookingStatus status;
  final double amount;
  final bool isPaid;
  final String? paymentId;
  final String? cancellationReason;
  final RefundStatus refundStatus;
  final String? refundId;
  final DateTime? paymentLockUntil;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Booking({
    required this.id,
    required this.userId,
    required this.venueId,
    required this.venueName,
    required this.gameType,
    required this.bookingDate,
    required this.timeSlot,
    required this.status,
    required this.amount,
    this.isPaid = false,
    this.paymentId,
    this.cancellationReason,
    this.refundStatus = RefundStatus.none,
    this.refundId,
    this.paymentLockUntil,
    required this.createdAt,
    this.updatedAt,
  });

  // Create Booking from Firestore document
  factory Booking.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Booking(
      id: doc.id,
      userId: data['userId'] ?? '',
      venueId: data['venueId'] ?? '',
      venueName: data['venueName'] ?? '',
      gameType: data['gameType'] ?? '',
      bookingDate: (data['bookingDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      timeSlot: data['timeSlot'] ?? '',
      status: _statusFromString(data['status']),
      amount: (data['amount'] ?? 0).toDouble(),
      isPaid: data['isPaid'] ?? false,
      paymentId: data['paymentId'],
      cancellationReason: data['cancellationReason'],
      refundStatus: _refundStatusFromString(data['refundStatus']),
      refundId: data['refundId'],
      paymentLockUntil: (data['paymentLockUntil'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  // Convert Booking to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'venueId': venueId,
      'venueName': venueName,
      'gameType': gameType,
      'bookingDate': Timestamp.fromDate(bookingDate),
      'timeSlot': timeSlot,
      'status': status.name,
      'amount': amount,
      'isPaid': isPaid,
      'paymentId': paymentId,
      'cancellationReason': cancellationReason,
      'refundStatus': refundStatus.name,
      'refundId': refundId,
      'paymentLockUntil': paymentLockUntil != null ? Timestamp.fromDate(paymentLockUntil!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  // Helper to convert string to BookingStatus
  static BookingStatus _statusFromString(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return BookingStatus.confirmed;
      case 'cancelled':
        return BookingStatus.cancelled;
      case 'completed':
        return BookingStatus.completed;
      default:
        return BookingStatus.pending;
    }
  }

  // Helper to convert string to RefundStatus
  static RefundStatus _refundStatusFromString(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return RefundStatus.pending;
      case 'processed':
        return RefundStatus.processed;
      case 'failed':
        return RefundStatus.failed;
      default:
        return RefundStatus.none;
    }
  }

  // Create a copy with modified fields
  Booking copyWith({
    String? id,
    String? userId,
    String? venueId,
    String? venueName,
    String? gameType,
    DateTime? bookingDate,
    String? timeSlot,
    BookingStatus? status,
    double? amount,
    bool? isPaid,
    String? paymentId,
    String? cancellationReason,
    RefundStatus? refundStatus,
    String? refundId,
    DateTime? paymentLockUntil,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      gameType: gameType ?? this.gameType,
      bookingDate: bookingDate ?? this.bookingDate,
      timeSlot: timeSlot ?? this.timeSlot,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      isPaid: isPaid ?? this.isPaid,
      paymentId: paymentId ?? this.paymentId,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      refundStatus: refundStatus ?? this.refundStatus,
      refundId: refundId ?? this.refundId,
      paymentLockUntil: paymentLockUntil ?? this.paymentLockUntil,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'Booking(id: $id, venue: $venueName, date: $bookingDate, status: ${status.name})';
  }
}
