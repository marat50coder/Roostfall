import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

import '../ledger/dusk_packs.dart';

class CloakTag {
  CloakTag._();

  static String _tag = '';

  static String get stamp {
    if (_tag.isEmpty) return _standIn();
    return _tag;
  }

  static Future<void> warm() async {
    try {
      final DeviceInfoPlugin plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final AndroidDeviceInfo info = await plugin.androidInfo;
        _tag = _buildAndroid(
          release: info.version.release,
          brand: _cap(info.brand),
          model: info.model,
          buildTag: info.display.isNotEmpty ? info.display : info.id,
        );
      } else if (Platform.isIOS) {
        final IosDeviceInfo info = await plugin.iosInfo;
        _tag = _buildIos(info.systemVersion);
      }
    } catch (_) {
      _tag = _standIn();
    }
  }

  // GAME THEME CATEGORY: slot  (identity suffix omitted)
  static String _buildAndroid({
    required String release,
    required String brand,
    required String model,
    required String buildTag,
  }) {
    final String chrome = _or(peelChrome(), _fromCodes(_seedChromeVer));
    final String webkit = _or(peelWebkit(), _fromCodes(_seedWebkit));
    final String product = _or(peelUaProduct(), _fromCodes(_seedProduct));
    final String platformOpen = _or(peelUaLinuxOpen(), _fromCodes(_seedLinux));
    final String buildLabel = _or(peelUaBuildLabel(), _fromCodes(_seedBuild));
    final String platformClose = _or(peelUaBuildClose(), _fromCodes(_seedClose));
    final String engineLabel = _or(peelUaEngineLabel(), _fromCodes(_seedEngine));
    final String engineTail = _or(peelUaEngineTail(), _fromCodes(_seedTail));
    final String chromeLabel = _or(peelUaChromeLabel(), _fromCodes(_seedCrLab));
    final String safariLabel = _or(peelUaMobileSafari(), _fromCodes(_seedSaf));

    return '$product $platformOpen $release; $brand $model'
        '$buildLabel$buildTag$platformClose'
        '$engineLabel$webkit$engineTail'
        '$chromeLabel$chrome'
        '$safariLabel$webkit';
  }

  static String _buildIos(String iosVersion) {
    final String cpu = iosVersion.replaceAll('.', '_');
    final String webkit = _or(peelWebkit(), _fromCodes(_seedIosWebkit));
    final String product = _or(peelUaProduct(), _fromCodes(_seedProduct));
    final String engineLabel = _or(peelUaEngineLabel(), _fromCodes(_seedEngine));
    final String engineTail = _or(peelUaEngineTail(), _fromCodes(_seedTail));
    return '$product ${_fromCodes(_seedIosOpen)}$cpu${_fromCodes(_seedIosClose)}'
        '$engineLabel$webkit$engineTail'
        '${_fromCodes(_seedIosVer)}$iosVersion${_fromCodes(_seedIosSaf)}$webkit';
  }

  static String _standIn() => _buildAndroid(
        release: '15',
        brand: 'Samsung',
        model: 'SM-S931U',
        buildTag: 'AP3A.240905.015.A2',
      );

  static String _or(String encoded, String fallback) =>
      encoded.isNotEmpty ? encoded : fallback;

  static String _cap(String v) {
    if (v.isEmpty) return v;
    return v[0].toUpperCase() + v.substring(1);
  }

  static String _fromCodes(List<int> codes) => String.fromCharCodes(codes);

  static const List<int> _seedProduct = <int>[
    77, 111, 122, 105, 108, 108, 97, 47, 53, 46, 48
  ];
  static const List<int> _seedLinux = <int>[
    40, 76, 105, 110, 117, 120, 59, 32, 65, 110, 100, 114, 111, 105, 100
  ];
  static const List<int> _seedBuild = <int>[32, 66, 117, 105, 108, 100, 47];
  static const List<int> _seedClose = <int>[41];
  static const List<int> _seedEngine = <int>[
    32, 65, 112, 112, 108, 101, 87, 101, 98, 75, 105, 116, 47
  ];
  static const List<int> _seedTail = <int>[
    32, 40, 75, 72, 84, 77, 76, 44, 32, 108, 105, 107, 101, 32, 71, 101, 99,
    107, 111, 41
  ];
  static const List<int> _seedCrLab = <int>[
    32, 67, 104, 114, 111, 109, 101, 47
  ];
  static const List<int> _seedSaf = <int>[
    32, 77, 111, 98, 105, 108, 101, 32, 83, 97, 102, 97, 114, 105, 47
  ];
  static const List<int> _seedChromeVer = <int>[
    49, 52, 57, 46, 48, 46, 55, 54, 49, 52, 46, 56, 55
  ];
  static const List<int> _seedWebkit = <int>[53, 51, 55, 46, 51, 54];
  static const List<int> _seedIosWebkit = <int>[
    54, 48, 53, 46, 49, 46, 49, 53
  ];
  static const List<int> _seedIosOpen = <int>[
    40, 105, 80, 104, 111, 110, 101, 59, 32, 67, 80, 85, 32, 105, 80, 104,
    111, 110, 101, 32, 79, 83, 32
  ];
  static const List<int> _seedIosClose = <int>[
    32, 108, 105, 107, 101, 32, 77, 97, 99, 32, 79, 83, 32, 88, 41
  ];
  static const List<int> _seedIosVer = <int>[
    32, 86, 101, 114, 115, 105, 111, 110, 47
  ];
  static const List<int> _seedIosSaf = <int>[
    32, 77, 111, 98, 105, 108, 101, 47, 49, 53, 69, 49, 52, 56, 32, 83, 97,
    102, 97, 114, 105, 47
  ];
}
