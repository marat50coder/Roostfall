import 'dart:convert';

import '../gist/berth.dart';
import '../ledger/roost_mark.dart';
import 'dusk_fetch.dart';
import 'nest_box.dart';

class RulingPost {
  RulingPost(this._nest);

  final NestBox _nest;

  Future<Ruling> ask(Map<String, dynamic> body) async {
    final String href = RoostMark.endpoint;
    if (href.isEmpty) {
      return Ruling.closed('endpoint_missing');
    }

    try {
      final dynamic response = await duskFetch
          .post(
            Uri.parse(href),
            headers: const <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(Duration(seconds: RoostMark.rulingWaitSeconds));

      if (response.statusCode != 200) {
        return Ruling.closed('http_${response.statusCode}');
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map) return Ruling.closed('malformed');
      final Ruling ruling = Ruling.fromMap(
        Map<String, dynamic>.from(decoded),
      );

      if (ruling.hasHref) {
        await _nest.keepHref(ruling.href!, ruling.untilUnix);
      }
      return ruling;
    } catch (e) {
      return Ruling.closed('network:$e');
    }
  }
}
