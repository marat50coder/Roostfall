import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../ledger/dusk_packs.dart';
import '../ledger/roost_mark.dart';
import 'dusk_fetch.dart';

class TrailHook {
  TrailHook();

  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _install;
  Map<String, dynamic>? _deep;
  Map<String, dynamic>? _reopen;

  final Completer<Map<String, dynamic>> _installGate =
      Completer<Map<String, dynamic>>();
  final Completer<void> _deepGate = Completer<void>();

  bool _lit = false;
  bool _hushingOrganic = false;

  Future<void> light() async {
    if (_lit) return;
    _lit = true;

    final String key = RoostMark.afKey;
    if (key.isEmpty) {
      _closeInstall(<String, dynamic>{});
      _closeDeep();
      return;
    }

    final AppsFlyerOptions opts = AppsFlyerOptions(
      afDevKey: key,
      appId: RoostMark.storeNumericId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 12,
    );

    final AppsflyerSdk sdk = AppsflyerSdk(opts);
    _sdk = sdk;

    sdk.onInstallConversionData((dynamic raw) async {
      final Map<String, dynamic> payload = _flatten(raw);
      final String? status = payload['af_status']?.toString();
      if (status == 'Organic') {
        _hushingOrganic = true;
        await Future<void>.delayed(
          Duration(seconds: RoostMark.organicHoldSeconds),
        );
        final Map<String, dynamic>? rescued = await _pullGcd();
        _install = rescued ?? payload;
        _hushingOrganic = false;
      } else {
        _install = payload;
      }
      _closeInstall(_install ?? <String, dynamic>{});
    });

    sdk.onAppOpenAttribution((dynamic raw) {
      _reopen = _flatten(raw);
    });

    sdk.onDeepLinking((DeepLinkResult result) {
      final Map<String, dynamic>? click = result.deepLink?.clickEvent;
      if (click != null) {
        _deep = Map<String, dynamic>.from(click);
      }
      _closeDeep();
    });

    try {
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (_) {
      _closeInstall(<String, dynamic>{});
      _closeDeep();
    }
  }

  Future<void> waitSignals({int? installSeconds}) async {
    final int seconds = installSeconds ?? RoostMark.firstSignalSeconds;
    await Future.wait<void>(<Future<void>>[
      _installGate.future.timeout(
        Duration(seconds: seconds),
        onTimeout: () => <String, dynamic>{},
      ),
      _deepGate.future.timeout(
        Duration(seconds: RoostMark.deepWaitSeconds),
        onTimeout: () {},
      ),
    ]);
    if (_installGate.isCompleted) return;
    if (!_hushingOrganic) return;
    await _installGate.future.timeout(
      Duration(seconds: RoostMark.organicHoldSeconds + 14),
      onTimeout: () => <String, dynamic>{},
    );
  }

  Future<String?> uid() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> assemble({
    required String locale,
    String? pushToken,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};

    if (_install != null) body.addAll(_install!);
    _deep?.forEach((String k, dynamic v) => body.putIfAbsent(k, () => v));
    _reopen?.forEach((String k, dynamic v) => body.putIfAbsent(k, () => v));

    body['af_id'] = await uid() ?? '';
    body['bundle_id'] = RoostMark.applicationId;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = RoostMark.storeId;
    body['locale'] = locale;

    if (pushToken != null && pushToken.isNotEmpty) {
      body['push_token'] = pushToken;
    }
    final String project = RoostMark.fcmProject;
    if (project.isNotEmpty) {
      body['firebase_project_id'] = project;
    }

    assert(() {
      // ignore: avoid_print
      print('[perch.trail] pack ${jsonEncode(body)}');
      return true;
    }());
    return body;
  }

  Future<Map<String, dynamic>?> _pullGcd() async {
    try {
      final String? deviceUid = await uid();
      if (deviceUid == null) return null;
      final String applicationRef = Platform.isIOS
          ? RoostMark.storeNumericId
          : RoostMark.applicationId;
      final String href = peelGcdCallUrl(applicationRef, deviceUid);
      if (href.isEmpty) return null;

      final dynamic response = await duskFetch.get(
        Uri.parse(href),
        headers: <String, String>{
          'authorization': 'Bearer ${RoostMark.afKey}',
        },
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  void _closeInstall(Map<String, dynamic> data) {
    if (!_installGate.isCompleted) _installGate.complete(data);
  }

  void _closeDeep() {
    if (!_deepGate.isCompleted) _deepGate.complete();
  }

  static Map<String, dynamic> _flatten(dynamic raw) {
    if (raw is! Map) return <String, dynamic>{};
    final dynamic inner = raw['payload'] ?? raw['data'] ?? raw;
    if (inner is Map) {
      return inner.map(
        (dynamic k, dynamic v) =>
            MapEntry<String, dynamic>(k.toString(), v),
      );
    }
    return <String, dynamic>{};
  }
}
