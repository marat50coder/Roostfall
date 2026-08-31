import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../ledger/roost_mark.dart';

const List<String> _lookups = <String>[
  'ietf.org',
  'w3.org',
];

const Set<ConnectivityResult> _live = <ConnectivityResult>{
  ConnectivityResult.wifi,
  ConnectivityResult.mobile,
  ConnectivityResult.ethernet,
  ConnectivityResult.vpn,
  ConnectivityResult.bluetooth,
  ConnectivityResult.other,
};

class TideSniff {
  TideSniff({Connectivity? plug}) : _plug = plug ?? Connectivity();

  final Connectivity _plug;
  int _cursor = 0;

  Future<bool> hasLink() async {
    try {
      final List<ConnectivityResult> states = await _plug.checkConnectivity();
      return states.any(_live.contains);
    } catch (_) {
      return false;
    }
  }

  Future<bool> canReach() async {
    if (!await hasLink()) return false;
    final Duration cap = Duration(seconds: RoostMark.sniffWaitSeconds);
    for (int i = 0; i < _lookups.length; i++) {
      final String host = _lookups[(_cursor + i) % _lookups.length];
      try {
        final List<InternetAddress> hits =
            await InternetAddress.lookup(host).timeout(cap);
        if (hits.any((InternetAddress a) => a.rawAddress.isNotEmpty)) {
          _cursor = (_cursor + 1) % _lookups.length;
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  Stream<List<ConnectivityResult>> get shifts => _plug.onConnectivityChanged;
}
