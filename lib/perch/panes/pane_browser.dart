import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../ledger/roost_mark.dart';
import '../vein/cloak_tag.dart';
import '../vein/ember_pipe.dart';
import '../vein/ink_drops.dart';
import '../vein/nest_box.dart';
import '../vein/tide_sniff.dart';
import 'pane_silent.dart';

class PaneBrowser extends StatefulWidget {
  const PaneBrowser({
    super.key,
    required this.href,
    required this.nest,
    required this.ember,
  });

  final String href;
  final NestBox nest;
  final EmberPipe ember;

  @override
  State<PaneBrowser> createState() => _PaneBrowserState();
}

class _PaneBrowserState extends State<PaneBrowser>
    with WidgetsBindingObserver {
  late final WebViewController _view;
  bool _veil = true;
  bool _muted = false;
  bool _webCanBack = false;
  String? _lastMain;
  int _bounces = 0;
  Timer? _dropHold;
  Timer? _persistHold;
  StreamSubscription<List<ConnectivityResult>>? _linkSub;

  static const MethodChannel _chooser = MethodChannel('zenvora.nest.picker');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _immerse();
    _view = WebViewController();
    unawaited(_bootView());

    widget.ember.onWarmHref = (String href) {
      if (mounted) _view.loadRequest(Uri.parse(href));
    };

    _linkSub = TideSniff().shifts.listen((List<ConnectivityResult> rows) {
      final bool dead = rows.isNotEmpty &&
          rows.every((ConnectivityResult e) => e == ConnectivityResult.none);
      if (!dead) {
        _dropHold?.cancel();
        return;
      }
      _dropHold?.cancel();
      _dropHold = Timer(
        Duration(milliseconds: RoostMark.dropHoldMs),
        _goMute,
      );
    });
  }

  void _immerse() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _immerse();
  }

  Future<void> _bootView() async {
    await _view.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _view.setUserAgent(CloakTag.stamp);
    await _view.setBackgroundColor(Colors.black);
    await _view.enableZoom(false);
    await _view.setNavigationDelegate(NavigationDelegate(
      onPageStarted: (String url) {
        _noteHref(url);
        if (mounted) setState(() => _veil = true);
      },
      onPageFinished: (String url) {
        _noteHref(url);
        if (mounted) setState(() => _veil = false);
        _bounces = 0;
        InkDrops.paint(_view);
        _refreshHistory();
      },
      onUrlChange: (UrlChange change) {
        _noteHref(change.url);
        _refreshHistory();
      },
      onWebResourceError: _onFault,
      onNavigationRequest: _onNav,
    ));
    await _tuneAndroid();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await _view.loadRequest(Uri.parse(widget.href));
  }

  void _onFault(WebResourceError err) {
    if (err.isForMainFrame != true) return;

    final String blurb = err.description.toLowerCase();
    final bool loop = blurb.contains('too_many_redirects') ||
        blurb.contains('too many redirects') ||
        err.errorCode == -1007 ||
        err.errorCode == -9;

    if (loop && _lastMain != null && _bounces < RoostMark.bounceTries) {
      _bounces++;
      _view.loadRequest(Uri.parse(_lastMain!));
      return;
    }

    if (mounted) setState(() => _veil = true);

    final bool deadNet = blurb.contains('name_not_resolved') ||
        blurb.contains('err_name_not_resolved') ||
        blurb.contains('address_unreachable') ||
        blurb.contains('internet_disconnected') ||
        blurb.contains('network_changed') ||
        err.errorCode == -105 ||
        err.errorCode == -106 ||
        err.errorCode == -21 ||
        err.errorCode == -2 ||
        err.errorCode == -6;

    if (deadNet) {
      _goMute();
    } else {
      _checkMute();
    }
  }

  NavigationDecision _onNav(NavigationRequest req) {
    final Uri? uri = Uri.tryParse(req.url);
    if (uri == null) return NavigationDecision.prevent;
    const Set<String> inside = <String>{
      'http',
      'https',
      'about',
      'data',
      'blob',
    };
    if (inside.contains(uri.scheme)) {
      if (req.isMainFrame) _noteHref(req.url);
      return NavigationDecision.navigate;
    }
    final Uri? fallback = _httpFromOutside(uri);
    if (fallback != null) {
      if (req.isMainFrame) _noteHref(fallback.toString());
      _view.loadRequest(fallback);
      return NavigationDecision.prevent;
    }
    _handOff(uri);
    return NavigationDecision.prevent;
  }

  Uri? _httpFromOutside(Uri uri) {
    final String raw = uri.toString();
    const String token = 'S.browser_fallback_url=';
    final int at = raw.indexOf(token);
    if (at >= 0) {
      String tail = raw.substring(at + token.length);
      final int cut = tail.indexOf(';');
      if (cut >= 0) tail = tail.substring(0, cut);
      try {
        final Uri? found = Uri.tryParse(Uri.decodeComponent(tail));
        if (found != null &&
            (found.scheme == 'http' || found.scheme == 'https')) {
          return found;
        }
      } catch (_) {}
    }
    if (uri.scheme != 'intent') return null;
    String? next;
    for (final String part in raw.split(';')) {
      if (part.startsWith('scheme=')) next = part.substring(7);
    }
    if (next != 'http' && next != 'https') return null;
    if (!raw.startsWith('intent://')) return null;
    final String rest = raw.substring(9).split('#').first;
    if (rest.isEmpty) return null;
    return Uri.tryParse('$next://$rest');
  }

  Future<void> _tuneAndroid() async {
    if (!Platform.isAndroid) return;
    if (_view.platform is! AndroidWebViewController) return;
    final AndroidWebViewController ctl =
        _view.platform as AndroidWebViewController;

    await ctl.setMediaPlaybackRequiresUserGesture(false);
    await ctl.setOnPlatformPermissionRequest(
      (PlatformWebViewPermissionRequest r) => r.grant(),
    );
    await ctl.setOnShowFileSelector(_chooseFiles);
    await ctl.setMixedContentMode(MixedContentMode.alwaysAllow);
    await ctl.setGeolocationEnabled(true);
    await ctl.setGeolocationPermissionsPromptCallbacks(
      onShowPrompt: (GeolocationPermissionsRequestParams _) async {
        return const GeolocationPermissionsResponse(
          allow: true,
          retain: true,
        );
      },
    );

    final AndroidWebViewCookieManager cookies = AndroidWebViewCookieManager(
      AndroidWebViewCookieManagerCreationParams
          .fromPlatformWebViewCookieManagerCreationParams(
        const PlatformWebViewCookieManagerCreationParams(),
      ),
    );
    await cookies.setAcceptThirdPartyCookies(ctl, true);
  }

  Future<List<String>> _chooseFiles(FileSelectorParams params) async {
    try {
      final List<Object?>? picked =
          await _chooser.invokeMethod<List<Object?>>('open', <String, Object>{
        'many': params.mode == FileSelectorMode.openMultiple,
        'types': params.acceptTypes
            .where((String t) => t.trim().isNotEmpty)
            .toList(),
      });
      if (picked == null) return const <String>[];
      return picked.whereType<String>().toList();
    } catch (_) {
      return const <String>[];
    }
  }

  Future<void> _handOff(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _checkMute() async {
    if (_muted) return;
    final bool online = await TideSniff().canReach();
    if (online) return;
    _goMute();
  }

  bool _httpHref(String? raw) {
    if (raw == null || raw.isEmpty) return false;
    final Uri? uri = Uri.tryParse(raw);
    if (uri == null) return false;
    return uri.scheme == 'http' || uri.scheme == 'https';
  }

  void _noteHref(String? raw) {
    if (!_httpHref(raw)) return;
    if (_lastMain == raw) return;
    _lastMain = raw;
    _persistHold?.cancel();
    _persistHold = Timer(const Duration(milliseconds: 1180), () {
      widget.nest.keepHref(raw!, null);
    });
  }

  Future<void> _goMute() async {
    if (_muted || !mounted) return;
    _muted = true;
    String current = _lastMain ?? widget.href;
    try {
      final String? live = await _view.currentUrl();
      if (_httpHref(live)) current = live!;
    } catch (_) {}
    _lastMain = current;
    _persistHold?.cancel();
    try {
      await widget.nest.keepHref(current, null);
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PaneSilent(
          onRetryBuild: (_) => PaneBrowser(
            href: current,
            nest: widget.nest,
            ember: widget.ember,
          ),
        ),
      ),
    );
  }

  Future<void> _refreshHistory() async {
    try {
      final bool can = await _view.canGoBack();
      if (mounted && _webCanBack != can) {
        setState(() => _webCanBack = can);
      }
    } catch (_) {}
  }

  Future<void> _retreat() async {
    try {
      if (await _view.canGoBack()) {
        await _view.goBack();
        await _refreshHistory();
        return;
      }
    } catch (_) {}
    try {
      await _view.runJavaScript('window.history.back();');
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dropHold?.cancel();
    _persistHold?.cancel();
    _linkSub?.cancel();
    widget.ember.onWarmHref = null;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool wide =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) async {
        if (didPop) return;
        await _retreat();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        // Do not shrink the WebView when the IME opens. The page
        // lifts the focused field via visualViewport.
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Padding(
              padding: MediaQuery.viewPaddingOf(context),
              child: WebViewWidget(controller: _view),
            ),
            if (_veil && !wide)
              const ColoredBox(
                color: Color(0x80000000),
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFFF3C14B)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
