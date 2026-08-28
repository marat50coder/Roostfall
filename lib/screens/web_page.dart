import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme/palette.dart';
import '../widgets/chrome.dart';

class WebPage extends StatefulWidget {
  const WebPage({super.key, required this.title, required this.url});
  final String title;
  final String url;

  @override
  State<WebPage> createState() => _WebPageState();
}

class _WebPageState extends State<WebPage> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() {
            _loading = true;
            _error = null;
          }),
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (mounted) {
              setState(() {
                _loading = false;
                _error = error.description;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Palette.panelSolid,
        foregroundColor: Palette.cream,
        title: Text(
          widget.title,
          style: const TextStyle(fontFamily: 'Fredoka'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading)
            const ColoredBox(
              color: Colors.white,
              child: Center(
                child: CircularProgressIndicator(color: Palette.gold),
              ),
            ),
          if (_error != null && !_loading)
            ColoredBox(
              color: Colors.white,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        size: 48,
                        color: Colors.black45,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Could not load the page. Check your connection and try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'Nunito', fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      RfButton(
                        label: 'Retry',
                        height: 48,
                        fontSize: 18,
                        onTap: () {
                          setState(() => _error = null);
                          _controller.reload();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
