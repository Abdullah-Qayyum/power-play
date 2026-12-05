import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../models/booking_model.dart';
import '../models/notification_model.dart';
import '../models/transaction_model.dart';
import '../services/venue_service.dart';
import 'notification_service.dart';
import '../models/venue_model.dart';
import '../utils/constants.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final NotificationService _notificationService = NotificationService();
  final VenueService _venueService = VenueService();
  
  // Get venue by ID
  Future<Venue?> getVenueById(String venueId) => _venueService.getVenueById(venueId);

  // Create booking
  Future<String> createBooking({
    required String venueId,
    required String venueName,
    required String gameType,
    required DateTime bookingDate,
    required String timeSlot,
    required double amount,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'You must be logged in to create a booking';
      }

      final normalizedDate = DateTime(bookingDate.year, bookingDate.month, bookingDate.day);
      final booking = Booking(
        id: '', // Will be set by Firestore
        userId: currentUser.uid,
        venueId: venueId,
        venueName: venueName,
        gameType: gameType,
        bookingDate: normalizedDate,
        timeSlot: timeSlot,
        status: BookingStatus.pending,
        amount: amount,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection(Collections.bookings)
          .add(booking.toFirestore());

      // Send notification to venue owner
      try {
        final venue = await _venueService.getVenueById(venueId);
        if (venue != null) {
          await _notificationService.createNotification(
            userId: venue.ownerId,
            title: 'New Booking Request',
            message: 'You have a new booking request for $venueName on ${bookingDate.day}/${bookingDate.month}/${bookingDate.year} at $timeSlot',
            type: NotificationType.bookingCreated,
            bookingId: docRef.id,
          );
        }
      } catch (e) {
        // Notification failed but booking succeeded - don't throw
      }

      return docRef.id;
    } catch (e) {
      throw 'Failed to create booking: $e';
    }
  }

  // Get user bookings
  Stream<List<Booking>> getUserBookings(String userId) {
    checkAndCancelExpiredBookings(userId);
    return _firestore
        .collection(Collections.bookings)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final bookings =
          snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList();
      bookings.sort((a, b) => (b.updatedAt ?? b.createdAt).compareTo(a.updatedAt ?? a.createdAt));
      return bookings;
    });
  }

  // Get venue bookings (for venue owners)
  Stream<List<Booking>> getVenueBookings(String venueId) {
    // Check for expired bookings for this venue
    _firestore
        .collection(Collections.bookings)
        .where('venueId', isEqualTo: venueId)
        .where('status', isEqualTo: BookingStatus.confirmed.name)
        .where('isPaid', isEqualTo: false)
        .get()
        .then((snapshot) {
      final now = DateTime.now();
      for (var doc in snapshot.docs) {
        final booking = Booking.fromFirestore(doc);
        final updateTime = booking.updatedAt ?? booking.createdAt;
        if (now.difference(updateTime).inMinutes >= 15) {
          updateBookingStatus(booking.id, BookingStatus.cancelled);
        }
      }
    });

    return _firestore
        .collection(Collections.bookings)
        .where('venueId', isEqualTo: venueId)
        .snapshots()
        .map((snapshot) {
      final bookings =
          snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList();
      bookings.sort((a, b) => (b.updatedAt ?? b.createdAt).compareTo(a.updatedAt ?? a.createdAt));
      return bookings;
    });
  }

  // Get bookings by status
  Stream<List<Booking>> getBookingsByStatus(
    String userId,
    BookingStatus status,
  ) {
    return getUserBookings(userId).map((bookings) {
      final filtered =
          bookings.where((b) => b.status == status).toList();
      filtered.sort((a, b) => b.bookingDate.compareTo(a.bookingDate));
      return filtered;
    });
  }

  // Get single booking
  Future<Booking?> getBookingById(String bookingId) async {
    try {
      final doc = await _firestore
          .collection(Collections.bookings)
          .doc(bookingId)
          .get();

      if (doc.exists) {
        return Booking.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get booking: $e';
    }
  }

  // Update booking status
  Future<void> updateBookingStatus(
    String bookingId,
    BookingStatus status,
  ) async {
    try {
      await _firestore.collection(Collections.bookings).doc(bookingId).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Send notification to user
      try {
        final booking = await getBookingById(bookingId);
        if (booking != null) {
          String title = '';
          String message = '';
          NotificationType notifType = NotificationType.bookingConfirmed;

          switch (status) {
            case BookingStatus.confirmed:
              title = 'Booking Confirmed!';
              message = 'Your booking for ${booking.venueName} has been confirmed';
              notifType = NotificationType.bookingConfirmed;
              break;
            case BookingStatus.cancelled:
              title = 'Booking Cancelled';
              message = 'Your booking for ${booking.venueName} has been cancelled';
              notifType = NotificationType.bookingCancelled;
              break;
            case BookingStatus.completed:
              title = 'Booking Completed';
              message = 'Your booking for ${booking.venueName} is now completed';
              notifType = NotificationType.bookingCompleted;
              break;
            default:
              return;
          }

          await _notificationService.createNotification(
            userId: booking.userId,
            title: title,
            message: message,
            type: notifType,
            bookingId: bookingId,
          );
        }
      } catch (e) {
        // Notification failed but status update succeeded
      }
    } catch (e) {
      throw 'Failed to update booking status: $e';
    }
  }

  // Lock slot for 10 minutes during payment
  Future<void> lockSlot(String bookingId) async {
    try {
      await _firestore.collection(Collections.bookings).doc(bookingId).update({
        'paymentLockUntil': Timestamp.fromDate(DateTime.now().add(const Duration(minutes: 10))),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to lock slot: $e';
    }
  }

  // Confirm booking and auto-reject others
  Future<void> confirmBooking(String bookingId) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) throw 'Booking not found';

      // 1. Confirm this booking
      await updateBookingStatus(bookingId, BookingStatus.confirmed);

      // 2. Auto-reject other PENDING requests for same slot
      final otherRequests = await _firestore
          .collection(Collections.bookings)
          .where('venueId', isEqualTo: booking.venueId)
          .where('bookingDate', isEqualTo: Timestamp.fromDate(booking.bookingDate))
          .where('timeSlot', isEqualTo: booking.timeSlot)
          .where('status', isEqualTo: BookingStatus.pending.name)
          .get();

      for (var doc in otherRequests.docs) {
        if (doc.id != bookingId) {
          await rejectBooking(doc.id, 'Slot already booked by another user');
        }
      }
    } catch (e) {
      throw 'Failed to confirm booking: $e';
    }
  }

  // Reject booking
  Future<void> rejectBooking(String bookingId, String reason) async {
    try {
      await _firestore.collection(Collections.bookings).doc(bookingId).update({
        'status': BookingStatus.cancelled.name,
        'cancellationReason': reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Notify user
      final booking = await getBookingById(bookingId);
      if (booking != null) {
        await _notificationService.createNotification(
          userId: booking.userId,
          title: 'Booking Rejected',
          message: 'Your request for ${booking.venueName} was rejected: $reason',
          type: NotificationType.bookingCancelled,
          bookingId: bookingId,
        );
      }
    } catch (e) {
      throw 'Failed to reject booking: $e';
    }
  }

  // Cancel booking
  Future<void> cancelBooking(String bookingId, {String? reason}) async {
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) throw 'Booking not found';

      final updates = <String, dynamic>{
        'status': BookingStatus.cancelled.name,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (reason != null) {
        updates['cancellationReason'] = reason;
      }

      // If already paid, trigger "refund"
      if (booking.isPaid) {
        updates['refundStatus'] = RefundStatus.pending.name;
      }

      await _firestore.collection(Collections.bookings).doc(bookingId).update(updates);

      // Notify user
      await _notificationService.createNotification(
        userId: booking.userId,
        title: 'Booking Cancelled',
        message: booking.isPaid 
            ? 'Your booking for ${booking.venueName} has been cancelled and a refund has been initiated.'
            : 'Your booking for ${booking.venueName} has been cancelled.',
        type: NotificationType.bookingCancelled,
        bookingId: bookingId,
      );

      // Simulate refund process if paid
      if (booking.isPaid) {
        _simulateRefundProcess(bookingId);
      }
    } catch (e) {
      throw 'Failed to cancel booking: $e';
    }
  }

  // Record a refund/reversal (Simulation)
  void _simulateRefundProcess(String bookingId) async {
    // Simulate some processing time
    await Future.delayed(const Duration(seconds: 5));
    
    try {
      final booking = await getBookingById(bookingId);
      if (booking == null) return;

      // Find the transaction record to mark as refunded
      final transSnapshot = await _firestore
          .collection('transactions')
          .where('bookingId', isEqualTo: bookingId)
          .where('status', isEqualTo: TransactionStatus.paid.name)
          .get();

      if (transSnapshot.docs.isNotEmpty) {
        final transId = transSnapshot.docs.first.id;
        await _firestore.collection('transactions').doc(transId).update({
           'status': TransactionStatus.refunded.name,
           'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Update booking with refund info
      await _firestore.collection(Collections.bookings).doc(bookingId).update({
        'refundStatus': RefundStatus.processed.name,
        'refundId': 'REF${DateTime.now().millisecondsSinceEpoch}',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Notify user about processed refund
      await _notificationService.createNotification(
        userId: booking.userId,
        title: 'Refund Processed',
        message: 'Your refund for ${booking.venueName} has been processed successfully.',
        type: NotificationType.info,
        bookingId: bookingId,
      );
    } catch (e) {
      // Refund simulation failed - log internally if needed
    }
  }

  // Complete booking
  Future<void> completeBooking(String bookingId) async {
    try {
      await updateBookingStatus(bookingId, BookingStatus.completed);
    } catch (e) {
      throw 'Failed to complete booking: $e';
    }
  }

  // Update payment status
  Future<void> updatePaymentStatus(
    String bookingId,
    bool isPaid,
    String? paymentId,
  ) async {
    try {
      await _firestore.collection(Collections.bookings).doc(bookingId).update({
        'isPaid': isPaid,
        'paymentId': paymentId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (isPaid) {
        final booking = await getBookingById(bookingId);
        if (booking != null) {
          // 1. Auto-confirm if pending
          if (booking.status == BookingStatus.pending) {
            await confirmBooking(bookingId);
          }

          // 2. Notify owner about payment
          final venue = await _venueService.getVenueById(booking.venueId);
          if (venue != null) {
             await _notificationService.createNotification(
              userId: venue.ownerId,
              title: 'Payment Received',
              message: 'Payment of Rs. ${booking.amount.toInt()} received for ${booking.venueName} booking (#${booking.id.substring(0, 8)})',
              type: NotificationType.info,
              bookingId: bookingId,
            );
          }
        }
      }
    } catch (e) {
      throw 'Failed to update payment status: $e';
    }
  }

  // Check if time slot is available
  Future<bool> isTimeSlotAvailable(
    String venueId,
    DateTime date,
    String timeSlot,
  ) async {
    try {
      final normalizedDate = DateTime(date.year, date.month, date.day);
      final snapshot = await _firestore
          .collection(Collections.bookings)
          .where('venueId', isEqualTo: venueId)
          .where('bookingDate', isEqualTo: Timestamp.fromDate(normalizedDate))
          .get();

      if (snapshot.docs.isEmpty) return true;

      final bookings = snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList();
      
      // Parse the requested range
      final requestedRange = _parseTimeRange(timeSlot);
      if (requestedRange == null) return false;

      for (var existing in bookings) {
        // Skip cancelled bookings
        if (existing.status == BookingStatus.cancelled) continue;
        
        // Skip pending bookings that aren't locked
        if (existing.status == BookingStatus.pending) {
          final now = DateTime.now();
          if (existing.paymentLockUntil == null || existing.paymentLockUntil!.isBefore(now)) {
            continue;
          }
        }

        final existingRange = _parseTimeRange(existing.timeSlot);
        if (existingRange == null) continue;

        // Overlap check: (s1 < e2) && (s2 < e1)
        if (requestedRange['start']! < existingRange['end']! &&
            existingRange['start']! < requestedRange['end']!) {
          return false;
        }
      }

      return true;
    } catch (e) {
      throw 'Failed to check availability: $e';
    }
  }

  Map<String, double>? _parseTimeRange(String range) {
    try {
      final parts = range.split(' - ');
      if (parts.length != 2) return null;
      return {
        'start': _parseTimeToDouble(parts[0]),
        'end': _parseTimeToDouble(parts[1]),
      };
    } catch (e) {
      return null;
    }
  }

  double _parseTimeToDouble(String time) {
    final parts = time.split(' ');
    final hm = parts[0].split(':');
    double hour = double.parse(hm[0]);
    final min = double.parse(hm[1]);
    final ampm = parts[1];
    
    if (ampm == 'PM' && hour < 12) hour += 12;
    if (ampm == 'AM' && hour == 12) hour = 0;
    
    return hour + (min / 60.0);
  }

  // Get upcoming bookings
  Stream<List<Booking>> getUpcomingBookings(String userId) {
    // Fetch all bookings for the user and filter locally to avoid index errors
    return getUserBookings(userId).map((bookings) {
      final now = DateTime.now();
      // Use date-only comparison or just simple greater than
      // Most bookings are for future dates, but same day should also be included
      final upcoming = bookings.where((b) {
        // Simple comparison: if bookingDate is today (any time) or in future
        final today = DateTime(now.year, now.month, now.day);
        final bDate = DateTime(b.bookingDate.year, b.bookingDate.month, b.bookingDate.day);
        
        return (bDate.isAtSameMomentAs(today) || bDate.isAfter(today)) && 
               (b.status == BookingStatus.pending || b.status == BookingStatus.confirmed);
      }).toList();
      
      // Sort by date (nearest first)
      upcoming.sort((a, b) => a.bookingDate.compareTo(b.bookingDate));
      return upcoming;
    });
  }

  // Get past bookings
  Stream<List<Booking>> getPastBookings(String userId) {
    return getUserBookings(userId).map((bookings) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      
      final past = bookings.where((b) {
        final bDate = DateTime(b.bookingDate.year, b.bookingDate.month, b.bookingDate.day);
        return bDate.isBefore(today) || 
               b.status == BookingStatus.completed || 
               b.status == BookingStatus.cancelled;
      }).toList();
      
      // Sort by date (most recent first)
      past.sort((a, b) => b.bookingDate.compareTo(a.bookingDate));
      return past;
    });
  }

  // Get booking statistics for venue owner
  Future<Map<String, dynamic>> getVenueBookingStats(String venueId) async {
    try {
      final snapshot = await _firestore
          .collection(Collections.bookings)
          .where('venueId', isEqualTo: venueId)
          .get();

      final bookings =
          snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList();

      final totalBookings = bookings.length;
      final confirmedBookings = bookings
          .where((b) => b.status == BookingStatus.confirmed)
          .length;
      final completedBookings = bookings
          .where((b) => b.status == BookingStatus.completed)
          .length;
      final cancelledBookings = bookings
          .where((b) => b.status == BookingStatus.cancelled)
          .length;
      final totalRevenue = bookings
          .where((b) => b.isPaid)
          .fold(0.0, (previousValue, b) => previousValue + b.amount);

      return {
        'totalBookings': totalBookings,
        'confirmedBookings': confirmedBookings,
        'completedBookings': completedBookings,
        'cancelledBookings': cancelledBookings,
        'totalRevenue': totalRevenue,
      };
    } catch (e) {
      throw 'Failed to get booking statistics: $e';
    }
  }

  // Check and cancel bookings that were confirmed but not paid within 15 mins
  Future<void> checkAndCancelExpiredBookings(String userId) async {
    try {
      final now = DateTime.now();
      final expiredBookings = await _firestore
          .collection(Collections.bookings)
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: BookingStatus.confirmed.name)
          .where('isPaid', isEqualTo: false)
          .get();

      for (var doc in expiredBookings.docs) {
        final booking = Booking.fromFirestore(doc);
        // updatedAt is set when status changes to 'confirmed'
        final updateTime = booking.updatedAt ?? booking.createdAt;
        if (now.difference(updateTime).inMinutes >= 15) {
          // updateBookingStatus already sends a notification, but we can add a more specific one here if needed
          // To avoid duplicates, we'll just use updateBookingStatus
          await updateBookingStatus(booking.id, BookingStatus.cancelled);
        }
      }
    } catch (e) {
      // Error in auto-cancellation - log internally if needed
    }
  }
}
