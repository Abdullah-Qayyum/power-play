import 'dart:async';

class PaymentService {
  // Singleton pattern
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  /// Processes a test payment in sandbox mode.
  /// Simulates network delay and potential failures.
  Future<String> processTestPayment({
    required double amount,
    required String method,
  }) async {
    // 1. Simulate network latency
    await Future.delayed(const Duration(seconds: 2));

    // 2. Simulate failure conditions for testing
    // If amount ends in .99, simulate a failure
    if (amount.toString().endsWith('.99')) {
      throw 'Sandbox Payment Error: Insufficient funds in test account.';
    }

    // 3. Return a dummy transaction ID
    return 'TEST-PAY-${DateTime.now().millisecondsSinceEpoch}';
  }
}
