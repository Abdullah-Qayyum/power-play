import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services/booking_service.dart';
import 'models/venue_model.dart';
import 'utils/constants.dart';

class BookingFormScreen extends StatefulWidget {
  final String venueId;
  final String venueName;
  final String gameType;
  final double pricePerHour;
  final List<String> availableTimeSlots;

  const BookingFormScreen({
    super.key,
    required this.venueId,
    required this.venueName,
    required this.gameType,
    required this.pricePerHour,
    required this.availableTimeSlots,
  });

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final BookingService _bookingService = BookingService();

  bool _isLoading = false;
  DateTime? _selectedDate;
  String? _fromTime;
  String? _toTime;

  double get _totalAmount {
    if (_fromTime == null || _toTime == null) return widget.pricePerHour;
    
    try {
      final start = _parseTimeToDouble(_fromTime!);
      final end = _parseTimeToDouble(_toTime!);
      final duration = end - start;
      return duration > 0 ? duration * widget.pricePerHour : widget.pricePerHour;
    } catch (e) {
      return widget.pricePerHour;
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

  List<String> _generateHours(String start, String end) {
    var startVal = _parseTimeToDouble(start);
    final endVal = _parseTimeToDouble(end);
    
    // If selected date is today, start from current hour + 1
    if (_selectedDate != null) {
      final now = DateTime.now();
      final isToday = _selectedDate!.year == now.year && 
                      _selectedDate!.month == now.month && 
                      _selectedDate!.day == now.day;
      
      if (isToday) {
        final currentHour = now.hour + (now.minute / 60.0);
        if (currentHour > startVal) {
          startVal = currentHour.ceilToDouble(); // Start from next full hour
        }
      }
    }

    List<String> list = [];
    for (double i = startVal; i <= endVal; i += 1.0) {
      list.add(_formatDoubleToTime(i));
    }
    return list;
  }

  String _formatDoubleToTime(double val) {
    int hour = val.toInt();
    int min = ((val - hour) * 60).toInt();
    String ampm = 'AM';
    
    if (hour >= 12) {
      ampm = 'PM';
      if (hour > 12) hour -= 12;
    }
    if (hour == 0) hour = 12;
    
    return '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')} $ampm';
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surface,
              onSurface: Colors.white,
            ), dialogTheme: DialogThemeData(backgroundColor: AppColors.surface),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _processBooking() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please select a date'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      if (_fromTime == null || _toTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please select a time range'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        // Check availability
        final timeSlot = '$_fromTime - $_toTime';
        final isAvailable = await _bookingService.isTimeSlotAvailable(
          widget.venueId,
          _selectedDate!,
          timeSlot,
        );

        if (!isAvailable) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                    'This time slot is already booked. Please choose another one.'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }

        if (mounted) {
          // Show loading
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );



          await _bookingService.createBooking(
            venueId: widget.venueId,
            venueName: widget.venueName,
            gameType: widget.gameType,
            bookingDate: _selectedDate!,
            timeSlot: '$_fromTime - $_toTime',
            amount: _totalAmount,
          );

          if (mounted) {
            Navigator.pop(context); // Pop loading
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Booking request sent successfully! Wait for owner approval.'),
                backgroundColor: AppColors.success,
              ),
            );
            Navigator.pop(context); // Pop form
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error checking availability: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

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
          'Book Venue',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Venue Info Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.surfaceLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.venueName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.sports,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                widget.gameType,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.payments_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              Text(
                                '${widget.pricePerHour.toInt()}/hour',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Date Selection
                    const Text(
                      'Select Date',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _selectDate,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                _selectedDate != null
                                    ? AppColors.primary
                                    : AppColors.surfaceLight,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color:
                                  _selectedDate != null
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _selectedDate != null
                                  ? DateFormat(
                                    'EEEE, MMMM d, y',
                                  ).format(_selectedDate!)
                                  : 'Choose a date',
                              style: TextStyle(
                                fontSize: 16,
                                color:
                                    _selectedDate != null
                                        ? Colors.white
                                        : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Time Slot Selection
                    const Text(
                      'Select Time Slot',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (_selectedDate == null)
                      Center(
                        child: Text(
                          'Please select a date first',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    else
                      FutureBuilder<Venue?>(
                        future: _bookingService.getVenueById(widget.venueId), // I need a way to get the venue or just use the passed slots
                        builder: (context, venueSnapshot) {
                          final venue = venueSnapshot.data;
                          final start = venue?.startTime ?? '06:00 AM';
                          final end = venue?.endTime ?? '10:00 PM';
                          
                          // Simplified list of hours between start and end
                          final hours = _generateHours(start, end);

                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _fromTime,
                                      decoration: InputDecoration(
                                        labelText: 'From',
                                        labelStyle: const TextStyle(color: Colors.grey),
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: const BorderSide(color: AppColors.surfaceLight),
                                        ),
                                      ),
                                      dropdownColor: AppColors.surface,
                                      style: const TextStyle(color: Colors.white),
                                      items: hours.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _fromTime = val;
                                          // If toTime is now invalid (<= fromTime), clear it
                                          if (_toTime != null && _fromTime != null) {
                                            if (_parseTimeToDouble(_toTime!) <= _parseTimeToDouble(_fromTime!)) {
                                              _toTime = null;
                                            }
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _toTime,
                                      decoration: InputDecoration(
                                        labelText: 'To',
                                        labelStyle: const TextStyle(color: Colors.grey),
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: const BorderSide(color: AppColors.surfaceLight),
                                        ),
                                      ),
                                      dropdownColor: AppColors.surface,
                                      style: const TextStyle(color: Colors.white),
                                      items: hours.where((h) {
                                        if (_fromTime == null) return true;
                                        return _parseTimeToDouble(h) > _parseTimeToDouble(_fromTime!);
                                      }).map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                                      onChanged: (val) => setState(() => _toTime = val),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),

            // Bottom Bar with Total and Book Button
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total Amount',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Rs. ${_totalAmount.toInt()}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _processBooking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Send Booking Request',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
