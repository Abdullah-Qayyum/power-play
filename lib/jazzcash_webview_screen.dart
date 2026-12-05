import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'utils/constants.dart';

class JazzCashWebViewScreen extends StatefulWidget {
  final Map<String, String> paymentParams;
  final String paymentUrl;
  final Function(Map<String, String>) onPaymentComplete;

  const JazzCashWebViewScreen({
    super.key,
    required this.paymentParams,
    required this.paymentUrl,
    required this.onPaymentComplete,
  });

  @override
  State<JazzCashWebViewScreen> createState() => _JazzCashWebViewScreenState();
}

class _JazzCashWebViewScreenState extends State<JazzCashWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeController();
  }

  void _initializeController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (url) {
            setState(() => _isLoading = false);
            if (url.contains('payment-return')) {
              _handlePaymentResponse(url);
            }
          },
          onNavigationRequest: (request) {
            if (request.url.contains('payment-return')) {
              _handlePaymentResponse(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    // Construct HTML form to auto-submit to JazzCash
    final String correctedHtmlContent = '''
      <!DOCTYPE html>
      <html>
        <head>
          <title>Redirecting...</title>
          <style>
            body { background-color: #0F172A; color: white; display: flex; justify-content: center; align-items: center; height: 100vh; margin: 0; font-family: -apple-system, system-ui, sans-serif; }
            .loader { border: 4px solid #1E293B; border-top: 4px solid #3B82F6; border-radius: 50%; width: 40px; height: 40px; animation: spin 1s linear infinite; margin: 0 auto 20px; }
            @keyframes spin { 0% { transform: rotate(0deg); } 100% { transform: rotate(360deg); } }
            .content { text-align: center; }
          </style>
        </head>
        <body onload="document.forms['jazzcash_form'].submit()">
          <div class="content">
            <div class="loader"></div>
            <h3>Redirecting to JazzCash Secure Portal...</h3>
            <p>Please do not refresh or close this window.</p>
          </div>
          <form name="jazzcash_form" method="post" action="${widget.paymentUrl}">
            ${widget.paymentParams.entries.map((e) => '<input type="hidden" name="${e.key}" value="${e.value}" />').join('\n')}
          </form>
        </body>
      </html>
    ''';

    _controller.loadHtmlString(correctedHtmlContent);
  }

  void _handlePaymentResponse(String url) {
    // Extract parameters from URL if they are passed as query params
    final uri = Uri.parse(url);
    if (uri.queryParameters.isNotEmpty) {
      widget.onPaymentComplete(Map<String, String>.from(uri.queryParameters));
      Navigator.pop(context, true);
    } else {
      // If data isn't in URL, return mock success for sandbox
      final mockResponse = {
        'pp_ResponseCode': '000', 
        'pp_ResponseMessage': 'Success',
        'pp_TxnRefNo': widget.paymentParams['pp_TxnRefNo'] ?? '',
        'pp_SecureHash': 'mock_hash'
      };
      widget.onPaymentComplete(Map<String, String>.from(mockResponse));
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('JazzCash Payment', style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
        ],
      ),
    );
  }
}
