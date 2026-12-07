import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../domain/entities/checkout.dart';

typedef PaymentWebViewBuilder =
    Widget Function(Checkout checkout, VoidCallback onReturn);

/// VNPay's payment page. Calls [onReturn] once, as soon as the page heads for the return URL (which is not loaded:
/// the app takes over and asks the API, since only VNPay's IPN changes the ticket).
class PaymentWebView extends StatefulWidget {
  const PaymentWebView({
    super.key,
    required this.checkout,
    required this.onReturn,
  });
  final Checkout checkout;
  final VoidCallback onReturn;

  /// Widget tests have no platform web view: they install a stand-in here.
  static PaymentWebViewBuilder? testBuilder;

  @override
  State<PaymentWebView> createState() => _PaymentWebViewState();
}

class _PaymentWebViewState extends State<PaymentWebView> {
  WebViewController? _controller;
  var _progress = 0;
  var _returned = false;

  bool _isReturn(String url) =>
      widget.checkout.returnUrl.isNotEmpty &&
      url.startsWith(widget.checkout.returnUrl);

  void _done() {
    if (_returned) return;
    _returned = true;
    widget.onReturn();
  }

  @override
  void initState() {
    super.initState();
    if (PaymentWebView.testBuilder != null) return;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted) // VNPay's page needs it
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (!_isReturn(request.url)) return NavigationDecision.navigate;
            _done();
            return NavigationDecision.prevent;
          },
          // Some redirects skip onNavigationRequest.
          onPageStarted: (url) {
            if (_isReturn(url)) _done();
          },
          onProgress: (p) => mounted ? setState(() => _progress = p) : null,
        ),
      )
      ..loadRequest(Uri.parse(widget.checkout.url));
  }

  @override
  Widget build(BuildContext context) {
    final test = PaymentWebView.testBuilder;
    if (test != null) return test(widget.checkout, _done);
    return Column(
      children: [
        SizedBox(
          height: 2,
          child: _progress < 100
              ? LinearProgressIndicator(value: _progress / 100)
              : null,
        ),
        Expanded(child: WebViewWidget(controller: _controller!)),
      ],
    );
  }
}
