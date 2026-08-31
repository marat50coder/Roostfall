import 'dusk_packs.dart';

abstract final class RoostMark {
  static const String applicationId = 'com.roostfall.zenvora';
  static const String marketId = 'com.roostfall.zenvora';
  static const String displayName = 'Roostfall';
  static const String storeNumericId = '';

  /// 3 days + 5 hours. Skip hides the invite until this window lapses.
  static const int hushSeconds = 277200;
  static const int organicHoldSeconds = 7;
  static const int rulingWaitSeconds = 24;
  static const int firstSignalSeconds = 26;
  static const int againSignalSeconds = 6;
  static const int deepWaitSeconds = 4;
  static const int sniffWaitSeconds = 5;
  static const int dropHoldMs = 740;
  static const int bounceTries = 4;
  static const int hrefFreshSeconds = 13 * 24 * 60 * 60;

  static String get endpoint => peelEndpoint();
  static String get afKey => peelAfKey();
  static String get fcmProject => peelFcmProject();

  static String get storeId {
    if (storeNumericId.isNotEmpty) return 'id$storeNumericId';
    return marketId;
  }

  static bool get stackReady =>
      endpoint.isNotEmpty && afKey.isNotEmpty && fcmProject.isNotEmpty;
}
