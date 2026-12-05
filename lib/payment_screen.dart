import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'utils/constants.dart';
import 'receipt_screen.dart';
import 'models/transaction_model.dart';
import 'services/booking_service.dart';
import 'services/payment_service.dart';
import 'services/venue_service.dart';
import 'services/auth_service.dart';
// import 'services/jazzcash_service.dart';
// import 'jazzcash_webview_screen.dart';
import 'mock_wallet_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentScreen extends StatefulWidget {
  final String venueName;
  final DateTime date;
  final String time;
  final String venueId;
  final String gameType;
  final String totalAmount;
  final String? bookingId;

  const PaymentScreen({
    super.key,
    required this.venueName,
    required this.date,
    required this.time,
    required this.totalAmount,
    required this.venueId,
    required this.gameType,
    this.bookingId,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String selectedPaymentMethod = 'JazzCash';
  bool _isProcessing = false;
  String? _currentBookingId;

  @override
  void initState() {
    super.initState();
    _currentBookingId = widget.bookingId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1221),
      body: SafeArea(
        child: Column(
          children: [
            // Sandbox Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
              color: Colors.amber[900]?.withValues(alpha: 0.2),
              child: Row(
                children: [
                   Icon(Icons.science, color: Colors.amber[400], size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Sandbox Mode: No real money will be charged.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.amber[400],
                    ),
                  ),
                ],
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        'Payment',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Progress bar
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFF334155),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Step 2 of 3',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Booking Summary Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF334155),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Booking Summary',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildSummaryRow(
                            'Venue',
                            widget.venueName,
                          ),
                          const SizedBox(height: 12),
                          _buildSummaryRow(
                            'Date',
                            DateFormat('dd/MM/yyyy').format(widget.date),
                          ),
                          const SizedBox(height: 12),
                          _buildSummaryRow(
                            'Time',
                            widget.time,
                          ),
                          const SizedBox(height: 20),
                          const Divider(
                            color: Color(0xFF334155),
                            thickness: 1,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Amount',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                widget.totalAmount,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF3B82F6),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Select Payment Method
                    const Text(
                      'Select Payment Method',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 16),
                    PaymentMethodCard(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'JazzCash',
                      subtitle: 'Mobile Wallet Payment (Sandbox)',
                      isSelected: selectedPaymentMethod == 'JazzCash',
                      onTap: () {
                        setState(() {
                          selectedPaymentMethod = 'JazzCash';
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    PaymentMethodCard(
                      icon: Icons.account_balance_wallet,
                      title: 'EasyPaisa',
                      subtitle: 'Mock Simulation (Always Stable)',
                      isSelected: selectedPaymentMethod == 'EasyPaisa',
                      onTap: () {
                        setState(() {
                          selectedPaymentMethod = 'EasyPaisa';
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    PaymentMethodCard(
                      icon: Icons.science_outlined,
                      title: 'Sandbox / Test Account',
                      subtitle: 'Use this to test the booking flow',
                      isSelected: selectedPaymentMethod == 'Sandbox',
                      onTap: () {
                        setState(() {
                          selectedPaymentMethod = 'Sandbox';
                        });
                      },
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Pay Now Button
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isProcessing
                          ? null
                          : () async {
                                setState(() => _isProcessing = true);
                                  try {
                                    final bookingService = BookingService();
                                    final paymentService = PaymentService();
                                    final authService = AuthService();
                                    
                                    final amountString = widget.totalAmount
                                        .replaceAll(RegExp(r'[^0-9.]'), '');
                                    final amount =
                                        double.tryParse(amountString) ?? 0.0;

                                    String paymentId = '';
                                    String bookingId = _currentBookingId ?? '';

                                    // Handle different payment methods
                                    if (selectedPaymentMethod == 'JazzCash') {
                                      // JazzCash Payment Flow (Simulated for Sandbox)
                                      // Create booking first if not exists
                                        if (bookingId.isEmpty) {
                                          bookingId = await bookingService.createBooking(
                                            venueId: widget.venueId,
                                            venueName: widget.venueName,
                                            gameType: widget.gameType,
                                            bookingDate: widget.date,
                                            timeSlot: widget.time,
                                            amount: amount,
                                          );
                                          if (mounted) {
                                            setState(() {
                                              _currentBookingId = bookingId;
                                            });
                                          }
                                        }

                                      // Use Mock Wallet for JazzCash in Sandbox to ensure stability
                                      if (!context.mounted) return;
                                      
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => MockWalletScreen(
                                            walletName: 'JazzCash',
                                            amount: amount,
                                            venueName: widget.venueName,
                                            onComplete: (success, txnId) async {
                                              if (success) {
                                                paymentId = txnId;
                                                await bookingService.updatePaymentStatus(
                                                    bookingId, true, paymentId);

                                                final venue = await VenueService()
                                                    .getVenueById(widget.venueId);
                                                final transaction = TransactionRecord(
                                                  id: '',
                                                  bookingId: bookingId,
                                                  userId: authService
                                                      .currentFirebaseUser!.uid,
                                                  ownerId: venue?.ownerId ?? '',
                                                  amount: amount,
                                                  status: TransactionStatus.paid,
                                                  paymentMethod:
                                                      selectedPaymentMethod,
                                                  timestamp: DateTime.now(),
                                                );

                                                final transDoc =
                                                    await FirebaseFirestore.instance
                                                        .collection('transactions')
                                                        .add(transaction.toFirestore());

                                                if (!context.mounted) return;
                                                
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: const Text('Booking Confirmed Successfully!'),
                                                    backgroundColor: AppColors.success,
                                                  ),
                                                );

                                                Navigator.pushReplacement(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        ReceiptScreen(
                                                      transactionId: transDoc.id,
                                                      bookingId: bookingId,
                                                      venueName: widget.venueName,
                                                      amount: amount,
                                                      date: widget.date,
                                                      timeSlot: widget.time,
                                                      paymentMethod:
                                                          selectedPaymentMethod,
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                          ),
                                        ),
                                      );
                                    } else if (selectedPaymentMethod == 'EasyPaisa') {
                                      // Mock Wallet Simulation
                                      if (bookingId.isEmpty) {
                                        bookingId = await bookingService.createBooking(
                                          venueId: widget.venueId,
                                          venueName: widget.venueName,
                                          gameType: widget.gameType,
                                          bookingDate: widget.date,
                                          timeSlot: widget.time,
                                          amount: amount,
                                        );
                                        if (mounted) {
                                          setState(() {
                                            _currentBookingId = bookingId;
                                          });
                                        }
                                      }

                                      if (!context.mounted) return;

                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => MockWalletScreen(
                                            walletName: 'EasyPaisa',
                                            amount: amount,
                                            venueName: widget.venueName,
                                            onComplete: (success, txnId) async {
                                              if (success) {
                                                paymentId = txnId;
                                                await bookingService.updatePaymentStatus(
                                                    bookingId, true, paymentId);

                                                final venue = await VenueService()
                                                    .getVenueById(widget.venueId);
                                                final transaction = TransactionRecord(
                                                  id: '',
                                                  bookingId: bookingId,
                                                  userId: authService
                                                      .currentFirebaseUser!.uid,
                                                  ownerId: venue?.ownerId ?? '',
                                                  amount: amount,
                                                  status: TransactionStatus.paid,
                                                  paymentMethod:
                                                      selectedPaymentMethod,
                                                  timestamp: DateTime.now(),
                                                );

                                                final transDoc =
                                                    await FirebaseFirestore.instance
                                                        .collection('transactions')
                                                        .add(transaction.toFirestore());

                                                if (!context.mounted) return;

                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: const Text('Booking Confirmed Successfully!'),
                                                    backgroundColor: AppColors.success,
                                                  ),
                                                );

                                                Navigator.pushReplacement(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        ReceiptScreen(
                                                      transactionId: transDoc.id,
                                                      bookingId: bookingId,
                                                      venueName: widget.venueName,
                                                      amount: amount,
                                                      date: widget.date,
                                                      timeSlot: widget.time,
                                                      paymentMethod:
                                                          selectedPaymentMethod,
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                          ),
                                        ),
                                      );
                                    } else {
                                      // Sandbox/Other Payment Methods
                                      paymentId = await paymentService.processTestPayment(
                                        amount: amount,
                                        method: selectedPaymentMethod,
                                      );

                                      // Use existing booking OR Create new one
                                      if (bookingId.isEmpty) {
                                        bookingId = await bookingService.createBooking(
                                          venueId: widget.venueId,
                                          venueName: widget.venueName,
                                          gameType: widget.gameType,
                                          bookingDate: widget.date,
                                          timeSlot: widget.time,
                                          amount: amount,
                                        );
                                        if (mounted) {
                                          setState(() {
                                            _currentBookingId = bookingId;
                                          });
                                        }
                                      }

                                      // Mark as paid
                                      await bookingService.updatePaymentStatus(
                                          bookingId, true, paymentId);

                                      // Record Transaction
                                      final venue = await VenueService().getVenueById(widget.venueId);
                                      final transaction = TransactionRecord(
                                        id: '',
                                        bookingId: bookingId,
                                        userId: authService.currentFirebaseUser!.uid,
                                        ownerId: venue?.ownerId ?? '',
                                        amount: amount,
                                        status: TransactionStatus.paid,
                                        paymentMethod: selectedPaymentMethod,
                                        timestamp: DateTime.now(),
                                      );
                                      
                                      final transDoc = await FirebaseFirestore.instance
                                          .collection('transactions')
                                          .add(transaction.toFirestore());

                                      if (!context.mounted) return;

                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: const Text('Booking Confirmed Successfully!'),
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                      
                                      // Show Receipt
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => ReceiptScreen(
                                            transactionId: transDoc.id,
                                            bookingId: bookingId,
                                            venueName: widget.venueName,
                                            amount: amount,
                                            date: widget.date,
                                            timeSlot: widget.time,
                                            paymentMethod: selectedPaymentMethod,
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        backgroundColor: const Color(0xFF1E293B),
                                        title: const Text('Payment Failed', style: TextStyle(color: Colors.white)),
                                        content: Text(e.toString(), style: const TextStyle(color: Colors.white70)),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context),
                                            child: const Text('OK'),
                                          ),
                                        ],
                                      ),
                                    );
                                  } finally {
                                  if (mounted) {
                                    setState(() => _isProcessing = false);
                                  }
                                }
                              },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Pay Now ${widget.totalAmount}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Your payment is secure and encrypted',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[400],
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

// Payment Method Card Widget
class PaymentMethodCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const PaymentMethodCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF3B82F6) : const Color(0xFF334155),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF0B1221),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF3B82F6),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
            // Checkbox
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
                border: Border.all(
                  color: isSelected ? const Color(0xFF3B82F6) : Colors.grey[600]!,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                Icons.check,
                color: Colors.white,
                size: 16,
              )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}