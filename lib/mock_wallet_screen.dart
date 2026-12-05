import 'package:flutter/material.dart';
import 'utils/constants.dart';

class MockWalletScreen extends StatefulWidget {
  final String walletName;
  final double amount;
  final String venueName;
  final Function(bool success, String txnId) onComplete;

  const MockWalletScreen({
    super.key,
    required this.walletName,
    required this.amount,
    required this.venueName,
    required this.onComplete,
  });

  @override
  State<MockWalletScreen> createState() => _MockWalletScreenState();
}

class _MockWalletScreenState extends State<MockWalletScreen> {
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  bool _isProcessing = false;

  Color get _brandColor {
    switch (widget.walletName.toLowerCase()) {
      case 'easypaisa':
        return const Color(0xFF1CAF5D);
      case 'jazzcash':
        return const Color(0xFFED1C24);
      default:
        return AppColors.primary;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    if (_phoneController.text.isEmpty || _pinController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter mobile number and PIN')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    // Simulate bank processing
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    // Simulate success
    widget.onComplete(true, 'MOCK-TXN-${DateTime.now().millisecondsSinceEpoch}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: _brandColor,
        elevation: 0,
        title: Text(
          '${widget.walletName} Checkout',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            color: _brandColor,
            width: double.infinity,
            child: Column(
              children: [
                const Text(
                  'Amount to Pay',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'Rs. ${widget.amount.toInt()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Paying to: ${widget.venueName}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text(
                    'Mobile Number',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'e.g. 03XXXXXXXXX',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[200]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[200]!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Wallet MPIN',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Enter 5-digit PIN',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[200]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[200]!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _processPayment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brandColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isProcessing
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Pay Securely',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                   const SizedBox(height: 24),
                   Center(
                     child: Text(
                       'This is a secure simulation for testing.',
                       style: TextStyle(color: Colors.grey[500], fontSize: 12),
                     ),
                   ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
