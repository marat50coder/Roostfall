import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../gist/berth.dart';
import '../ledger/roost_mark.dart';

const String _tag = 'qx8_';

class NestBox {
  NestBox({FlutterSecureStorage? vault})
      : _vault = vault ?? const FlutterSecureStorage();

  static const String _laneKey = '${_tag}lane';
  static const String _hrefKey = '${_tag}href';
  static const String _ttlKey = '${_tag}ttl';
  static const String _hushKey = '${_tag}hush';
  static const String _okKey = '${_tag}ok';
  static const String _osNoKey = '${_tag}osno';
  static const String _holdKey = '${_tag}hold';

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _vault;
  String? _hrefMem;

  Future<void> warm() async {
    _prefs = await SharedPreferences.getInstance();
    _hrefMem = await storedHref();
  }

  String? get lastKeptHref => _hrefMem;

  PathTrace get trace => PathTrace.fromStamp(_prefs.getString(_laneKey));

  Future<void> writeTrace(PathTrace value) =>
      _prefs.setString(_laneKey, value.stamp);

  Future<String?> storedHref() => _vault.read(key: _hrefKey);

  Future<void> keepHref(String href, int? untilUnix) async {
    _hrefMem = href;
    await _vault.write(key: _hrefKey, value: href);
    final int until = untilUnix ?? (_now() + RoostMark.hrefFreshSeconds);
    await _prefs.setInt(_ttlKey, until);
  }

  bool get hrefStale {
    final int? until = _prefs.getInt(_ttlKey);
    if (until == null) return true;
    return _now() >= until;
  }

  bool get pushGranted => _prefs.getBool(_okKey) ?? false;

  Future<void> writePushGranted(bool value) =>
      _prefs.setBool(_okKey, value);

  bool get pushBlockedByOs => _prefs.getBool(_osNoKey) ?? false;

  Future<void> writePushBlockedByOs() =>
      _prefs.setBool(_osNoKey, true);

  Future<void> writeHushUntil(int unixSeconds) =>
      _prefs.setInt(_hushKey, unixSeconds);

  bool get shouldOfferPush {
    if (pushGranted) return false;
    if (pushBlockedByOs) return false;
    final int? until = _prefs.getInt(_hushKey);
    if (until == null) return true;
    return _now() >= until;
  }

  Future<void> parkHref(String? href) async {
    if (href == null || href.isEmpty) {
      await _vault.delete(key: _holdKey);
    } else {
      await _vault.write(key: _holdKey, value: href);
    }
  }

  Future<String?> takeParkedHref() async {
    final String? href = await _vault.read(key: _holdKey);
    if (href != null) await _vault.delete(key: _holdKey);
    return href;
  }

  static int _now() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
