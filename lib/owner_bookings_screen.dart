import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'widgets/empty_state_widget.dart';
import 'widgets/confirmation_dialog.dart';
import 'services/venue_service.dart';
import 'services/booking_service.dart';
import 'models/venue_model.dart';
import 'models/booking_model.dart';
import 'utils/constants.dart';

class OwnerBookingsScreen extends StatefulWidget {
  const OwnerBookingsScreen({super.key});

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final VenueService _venueService = VenueService();
  final BookingService _bookingService = BookingService();
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  
  Venue? _selectedVenue;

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

  Future<void> _acceptBooking(String bookingId) async {
    try {
      await _bookingService.confirmBooking(bookingId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking accepted successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to accept booking: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _rejectBooking(String bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const ConfirmationDialog(
        title: 'Reject Booking',
        content: 'Are you sure you want to reject this booking?',
        confirmLabel: 'Reject',
        isDestructive: true,
      ),
    );

    if (confirmed == true) {
      try {
        await _bookingService.cancelBooking(bookingId, reason: 'Rejected by owner');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking rejected'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to reject booking: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  void _viewBookingDetails(Booking booking) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                    const Text(
                    'Booking Details',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildDetailRow('Booking ID', '#${booking.id.substring(0, min(8, booking.id.length))}...'),
              // _buildDetailRow('Customer', booking.userId), // TODO: Fetch user name if needed
              _buildDetailRow('Venue', booking.venueName),
              _buildDetailRow('Game', booking.gameType),
              _buildDetailRow(
                'Date',
                DateFormat('dd MMM yyyy').format(booking.bookingDate),
              ),
              _buildDetailRow('Time', booking.timeSlot),
              _buildDetailRow('Amount', 'Rs ${booking.amount.toInt()}'),
              _buildDetailRow('Status', booking.status.name.toUpperCase()),
              if (booking.isPaid)
                _buildDetailRow('Payment', 'Paid (ID: ${booking.paymentId ?? "N/A"})')
              else
                _buildDetailRow('Payment', 'Pending'),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[400])),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return const Center(child: Text('Please log in', style: TextStyle(color: Colors.white)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header and Venue Selector
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bookings',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              StreamBuilder<List<Venue>>(
                stream: _venueService.getVenuesByOwner(currentUser.uid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red));
                  }
                  
                  if (!snapshot.hasData) {
                    return const LinearProgressIndicator();
                  }

                  final venues = snapshot.data!;
                  
                  if (venues.isEmpty) {
                    return const Text('No venues found. Add a venue first.', style: TextStyle(color: Colors.grey));
                  }

                  // Set default selected venue if not set
                  if (_selectedVenue == null && venues.isNotEmpty) {
                    // Use addPostFrameCallback to avoid state change during build
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _selectedVenue == null && venues.isNotEmpty) {
                         setState(() {
                           _selectedVenue = venues.first;
                         });
                       }
                    });
                  }
                  
                  // If selected venue is not in the list (e.g. deleted), reset
                  if (_selectedVenue != null && !venues.any((v) => v.id == _selectedVenue!.id)) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                       if (mounted && venues.isNotEmpty) {
                         setState(() {
                           _selectedVenue = venues.first;
                         });
                       } else if (mounted && venues.isEmpty) {
                         setState(() {
                           _selectedVenue = null;
                         });
                       }
                     });
                  }

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<Venue>(
                        value: _selectedVenue,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF1E293B),
                        hint: const Text('Select Venue', style: TextStyle(color: Colors.grey)),
                        icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                        items: venues.map((Venue venue) {
                          return DropdownMenuItem<Venue>(
                            value: venue,
                            child: Text(venue.name),
                          );
                        }).toList(),
                        onChanged: (Venue? newValue) {
                          setState(() {
                            _selectedVenue = newValue;
                          });
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        // Tab Bar
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: const Color(0xFF3B82F6),
              borderRadius: BorderRadius.circular(12),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey[500],
            labelStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            tabs: const [
              Tab(text: 'Pending'),
              Tab(text: 'Confirmed'),
              Tab(text: 'Completed'),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Tab Content
        Expanded(
          child: StreamBuilder<List<Venue>>(
            stream: _venueService.getVenuesByOwner(currentUser.uid),
            builder: (context, venueSnapshot) {
              if (venueSnapshot.connectionState == ConnectionState.waiting && _selectedVenue == null) {
                return const Center(child: CircularProgressIndicator());
              }

              final venues = venueSnapshot.data ?? [];
              if (venues.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.storefront,
                  title: 'No Venues',
                  message: 'Add your first venue to start receiving bookings',
                );
              }

              if (_selectedVenue == null) {
                return const Center(child: CircularProgressIndicator());
              }

              return StreamBuilder<List<Booking>>(
                stream: _bookingService.getVenueBookings(_selectedVenue!.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
                  }

                  final allBookings = snapshot.data ?? [];
                  
                  final pendingBookings = allBookings
                      .where((b) => b.status == BookingStatus.pending)
                      .toList();
                  final confirmedBookings = allBookings
                      .where((b) => b.status == BookingStatus.confirmed)
                      .toList();
                  final completedBookings = allBookings
                      .where((b) => b.status == BookingStatus.completed || b.status == BookingStatus.cancelled)
                      .toList();

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildBookingsList(pendingBookings, 'pending'),
                      _buildBookingsList(confirmedBookings, 'confirmed'),
                      _buildBookingsList(completedBookings, 'completed'),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBookingsList(List<Booking> bookings, String type) {
    if (bookings.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.calendar_today_outlined,
        title: 'No $type bookings',
        message: 'No bookings in this category yet',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: OwnerBookingCard(
            booking: bookings[index],
            type: type,
            onAccept: () => _acceptBooking(bookings[index].id),
            onReject: () => _rejectBooking(bookings[index].id),
            onViewDetails: () => _viewBookingDetails(bookings[index]),
          ),
        );
      },
    );
  }
}

// Owner Booking Card Widget
class OwnerBookingCard extends StatelessWidget {
  final Booking booking;
  final String type;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onViewDetails;

  const OwnerBookingCard({
    super.key,
    required this.booking,
    required this.type,
    required this.onAccept,
    required this.onReject,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    if (booking.status == BookingStatus.pending) {
      statusColor = const Color(0xFFF59E0B);
    } else if (booking.status == BookingStatus.confirmed) {
      statusColor = const Color(0xFF10B981);
    } else if (booking.status == BookingStatus.completed) {
      statusColor = const Color(0xFF3B82F6);
    } else {
      statusColor = Colors.grey;
    }

    return GestureDetector(
      onTap: onViewDetails,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF334155), width: 1),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0B1221),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        'ID: ',
                        style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                      ),
                      Text(
                        '#${booking.id.substring(0, min(8, booking.id.length))}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3B82F6),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      booking.status.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Customer Info (Placeholder as we don't have user name in Booking yet)
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: Color(0xFF3B82F6),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.gameType,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              booking.venueName,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Rs ${booking.amount.toInt()}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Date, Time
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoChip(
                          Icons.calendar_today,
                          DateFormat('dd MMM').format(booking.bookingDate),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildInfoChip(
                          Icons.access_time,
                          booking.timeSlot,
                        ),
                      ),
                    ],
                  ),

                  if (booking.status == BookingStatus.pending) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onReject,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFEF4444),
                              side: const BorderSide(
                                color: Color(0xFFEF4444),
                                width: 1.5,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Reject',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: onAccept,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Accept',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1221),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.grey[500], size: 14),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[300],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

int min(int a, int b) => a < b ? a : b;
