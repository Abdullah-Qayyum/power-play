import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:flutter/foundation.dart';

class JazzCashService {
  // Sandbox Credentials - Replace with your actual credentials
  static const String merchantId = 'MC12345'; // Your Merchant ID
  static const String password = 'your_password'; // Your Password
  static const String integritySalt = 'your_integrity_salt'; // Your Integrity Salt
  static const String returnUrl = 'https://your-app.com/payment-return'; // Your return URL
  
  // Sandbox URL
  static const String paymentUrl = 'https://sandbox.jazzcash.com.pk/CustomerPortal/transactionmanagement/merchantform/';
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;

  /// Generate a unique transaction reference
  String _generateTxnRefNo() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final userId = _auth.currentUser?.uid.substring(0, 8) ?? 'guest';
    return 'T$timestamp$userId';
  }

  /// Generate secure hash for JazzCash transaction
  String _generateSecureHash(Map<String, String> params) {
    // Sort parameters alphabetically
    final sortedKeys = params.keys.toList()..sort();
    
    // Create hash string starting with integrity salt
    String hashString = integritySalt;
    
    for (var key in sortedKeys) {
      final value = params[key];
      // Skip the SecureHash field and empty/null values
      if (key != 'pp_SecureHash' && value != null && value.isNotEmpty) {
        hashString += '&$value';
      }
    }
    
    // Generate HMAC SHA256 hash
    final key = utf8.encode(integritySalt);
    final bytes = utf8.encode(hashString);
    final hmacSha256 = Hmac(sha256, key);
    final digest = hmacSha256.convert(bytes);
    
    final finalHash = digest.toString().toUpperCase();
    debugPrint('JazzCash Hash String: $hashString');
    debugPrint('JazzCash Final Hash: $finalHash');
    
    return finalHash;
  }

  /// Initialize JazzCash payment
  /// Returns payment parameters to be sent to JazzCash
  Future<Map<String, String>> initializePayment({
    required double amount,
    required String bookingId,
    required String description,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'User must be logged in to make payment';
      }

      // Generate transaction reference
      final txnRefNo = _generateTxnRefNo();
      
      // Current date and time in required format
      final now = DateTime.now();
      final txnDateTime = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final expiryDateTime = '${now.add(const Duration(hours: 1)).year}${now.add(const Duration(hours: 1)).month.toString().padLeft(2, '0')}${now.add(const Duration(hours: 1)).day.toString().padLeft(2, '0')}${now.add(const Duration(hours: 1)).hour.toString().padLeft(2, '0')}${now.add(const Duration(hours: 1)).minute.toString().padLeft(2, '0')}${now.add(const Duration(hours: 1)).second.toString().padLeft(2, '0')}';

      // Amount in paisa (multiply by 100)
      final amountInPaisa = (amount * 100).toInt().toString();

      // Build payment parameters
      final params = <String, String>{
        'pp_Version': '1.1',
        'pp_TxnType': 'MWALLET', // Mobile Wallet
        'pp_Language': 'EN',
        'pp_MerchantID': merchantId,
        'pp_SubMerchantID': '',
        'pp_Password': password,
        'pp_BankID': 'TBANK', // Test Bank for sandbox
        'pp_ProductID': 'RETL',
        'pp_TxnRefNo': txnRefNo,
        'pp_Amount': amountInPaisa,
        'pp_TxnCurrency': 'PKR',
        'pp_TxnDateTime': txnDateTime,
        'pp_BillReference': bookingId,
        'pp_Description': description,
        'pp_TxnExpiryDateTime': expiryDateTime,
        'pp_ReturnURL': returnUrl,
        'ppmpf_1': currentUser.email ?? '',
        'ppmpf_2': currentUser.uid,
        'ppmpf_3': bookingId,
      };

      // Generate secure hash
      final secureHash = _generateSecureHash(params);
      params['pp_SecureHash'] = secureHash;

      // Store transaction in Firestore for tracking
      await _firestore.collection('jazzcash_transactions').doc(txnRefNo).set({
        'txnRefNo': txnRefNo,
        'bookingId': bookingId,
        'userId': currentUser.uid,
        'amount': amount,
        'status': 'pending',
        'params': params,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return params;
    } catch (e) {
      throw 'Failed to initialize JazzCash payment: $e';
    }
  }

  /// Verify payment response from JazzCash
  Future<bool> verifyPaymentResponse(Map<String, String> response) async {
    try {
      // Extract response parameters
      final responseHash = response['pp_SecureHash'] ?? '';
      final txnRefNo = response['pp_TxnRefNo'] ?? '';
      
      // Remove hash from response for verification
      final paramsForHash = Map<String, String>.from(response);
      paramsForHash.remove('pp_SecureHash');
      
      // Generate hash from response
      final calculatedHash = _generateSecureHash(paramsForHash);
      
      // Verify hash matches
      if (responseHash != calculatedHash) {
        throw 'Payment verification failed: Invalid hash';
      }

      // Check response code
      final responseCode = response['pp_ResponseCode'] ?? '';
      final isSuccess = responseCode == '000'; // 000 = Success

      // Update transaction in Firestore
      await _firestore.collection('jazzcash_transactions').doc(txnRefNo).update({
        'status': isSuccess ? 'success' : 'failed',
        'response': response,
        'responseCode': responseCode,
        'responseMessage': response['pp_ResponseMessage'] ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return isSuccess;
    } catch (e) {
      throw 'Failed to verify payment: $e';
    }
  }

  /// Get transaction status
  Future<String> getTransactionStatus(String txnRefNo) async {
    try {
      final doc = await _firestore
          .collection('jazzcash_transactions')
          .doc(txnRefNo)
          .get();

      if (!doc.exists) {
        return 'not_found';
      }

      return doc.data()?['status'] ?? 'unknown';
    } catch (e) {
      throw 'Failed to get transaction status: $e';
    }
  }
}
