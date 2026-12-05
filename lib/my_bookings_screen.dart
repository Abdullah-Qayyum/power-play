import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:intl/intl.dart';
import 'services/booking_service.dart';
import 'models/booking_model.dart';
import 'utils/constants.dart';
import 'widgets/empty_state_widget.dart';
import 'widgets/confirmation_dialog.dart';
import 'payment_screen.dart';
import 'search_screen.dart';
import 'report_issue_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  final bool isStandalone;
  const MyBookingsScreen({super.key, this.isStandalone = false});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final BookingService _bookingService = BookingService();
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return Center(
        child: Text(
          'Please log in to view bookings',
          style: TextStyle(color: AppColors.textPrimary),
        ),
      );
    }

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header (only show if not standalone, or adjust style)
        if (!widget.isStandalone)
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Bookings',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Manage your game bookings',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

        // Tab Bar
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: Colors.white,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            tabs: const [
              Tab(text: 'Upcoming'),
              Tab(text: 'Past'),
              Tab(text: 'Cancelled'),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Tab Content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Upcoming Bookings
              _buildUpcomingBookings(currentUser.uid),
              // Past Bookings
              _buildPastBookings(currentUser.uid),
              // Cancelled Bookings
              _buildCancelledBookings(currentUser.uid),
            ],
          ),
        ),
      ],
    );

    if (widget.isStandalone) {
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
            'My Bookings',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: content,
      );
    }

    return content;
  }

  Widget _buildUpcomingBookings(String userId) {
    return StreamBuilder<List<Booking>>(
      stream: _bookingService.getUpcomingBookings(userId),
      builder: (context, snapshot) {
        return _buildBookingsList(snapshot, 'upcoming');
      },
    );
  }

  Widget _buildPastBookings(String userId) {
    return StreamBuilder<List<Booking>>(
      stream: _bookingService.getPastBookings(userId),
      builder: (context, snapshot) {
        return _buildBookingsList(snapshot, 'past');
      },
    );
  }

  Widget _buildCancelledBookings(String userId) {
    return StreamBuilder<List<Booking>>(
      stream: _bookingService.getBookingsByStatus(userId, BookingStatus.cancelled),
      builder: (context, snapshot) {
        return _buildBookingsList(snapshot, 'cancelled');
      },
    );
  }

  Widget _buildBookingsList(AsyncSnapshot<List<Booking>> snapshot, String type) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColors.error),
            const SizedBox(height: 16),
            Text(
              'Error loading bookings',
              style: TextStyle(fontSize: 18, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final bookings = snapshot.data ?? [];

    if (bookings.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.calendar_today_outlined,
        title: 'No $type bookings',
        message: 'Your $type bookings will appear here',
        actionLabel: type == 'upcoming' ? 'Find Venues' : null,
        onAction: type == 'upcoming'
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SearchScreen(),
                  ),
                );
              }
            : null,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: BookingCard(
            booking: bookings[index],
            type: type,
            onCancel: () => _cancelBooking(bookings[index].id),
          ),
        );
      },
    );
  }

  void _cancelBooking(String bookingId) {
    showDialog<bool>(
      context: context,
      builder: (context) => const ConfirmationDialog(
        title: 'Cancel Booking',
        content: 'Are you sure you want to cancel this booking?',
        confirmLabel: 'Cancel Booking',
        isDestructive: true,
      ),
    ).then((confirmed) async {
      if (!mounted) return;
      if (confirmed == true) {
        try {
          await _bookingService.cancelBooking(bookingId, reason: 'User cancelled');
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking cancelled successfully'),
              backgroundColor: AppColors.success,
            ),
          );
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to cancel booking: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    });
  }
}

class BookingCard extends StatelessWidget {
  final Booking booking;
  final String type;
  final VoidCallback? onCancel;

  const BookingCard({
    super.key,
    required this.booking,
    required this.type,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final bookingService = BookingService();
    Color statusColor;
    IconData statusIcon;

    switch (booking.status) {
      case BookingStatus.confirmed:
        statusColor = AppColors.success;
        statusIcon = Icons.check_circle;
        break;
      case BookingStatus.completed:
        statusColor = AppColors.primary;
        statusIcon = Icons.check_circle;
        break;
      case BookingStatus.cancelled:
        statusColor = AppColors.error;
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = AppColors.warning;
        statusIcon = Icons.pending;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceLight, width: 1),
      ),
      child: Column(
        children: [
          // Header with Status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  booking.venueName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(statusIcon, color: statusColor, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        booking.status.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Booking Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.sports, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      booking.gameType,
                      style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoChip(
                        Icons.calendar_today,
                        DateFormat('dd MMM yyyy').format(booking.bookingDate),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoChip(Icons.access_time, booking.timeSlot),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.surfaceLight),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Amount',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Rs ${booking.amount.toInt()}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        if (booking.status == BookingStatus.cancelled && booking.refundStatus != RefundStatus.none) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                booking.refundStatus == RefundStatus.processed 
                                    ? Icons.check_circle_outline 
                                    : Icons.pending_actions,
                                size: 14,
                                color: booking.refundStatus == RefundStatus.processed 
                                    ? AppColors.success 
                                    : AppColors.warning,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                booking.refundStatus == RefundStatus.processed 
                                    ? 'Refund Processed' 
                                    : 'Refund Pending',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: booking.refundStatus == RefundStatus.processed 
                                      ? AppColors.success 
                                      : AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ReportIssueScreen(
                                  bookingId: booking.id,
                                  venueName: booking.venueName,
                                  bookingDate: booking.bookingDate,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.report_problem_outlined,
                              size: 16, color: AppColors.error),
                          label: const Text(
                            'Report Issue',
                            style: TextStyle(
                                color: AppColors.error,
                                fontSize: 13,
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                        if (type == 'upcoming' && onCancel != null) ...[
                          if (booking.status == BookingStatus.confirmed &&
                              !booking.isPaid)
                            Padding(
                              padding:
                                  const EdgeInsets.only(left: 8, right: 8),
                              child: ElevatedButton(
                                onPressed: () async {
                                  // Lock the slot for 10 minutes before payment
                                  await bookingService.lockSlot(booking.id);

                                  if (!context.mounted) return;

                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PaymentScreen(
                                        venueName: booking.venueName,
                                        date: booking.bookingDate,
                                        time: booking.timeSlot,
                                        totalAmount:
                                            'Rs ${booking.amount.toInt()}',
                                        venueId: booking.venueId,
                                        gameType: booking.gameType,
                                        bookingId: booking.id,
                                      ),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text(
                                  'Pay Now',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white),
                                ),
                              ),
                            ),
                          ElevatedButton(
                            onPressed: onCancel,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 14),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}