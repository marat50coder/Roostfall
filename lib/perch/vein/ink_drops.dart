import 'package:webview_flutter/webview_flutter.dart';

import '../ledger/dusk_packs.dart';

class InkDrops {
  InkDrops._();

  static Future<void> paint(WebViewController controller) async {
    for (final String body in <String>[
      peelJsPad(),
      peelJsKeys(),
      peelJsDim(),
      peelJsHop(),
    ]) {
      if (body.isEmpty) continue;
      await controller.runJavaScript(body);
    }
  }
}
