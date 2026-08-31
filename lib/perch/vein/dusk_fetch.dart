import 'package:http/http.dart' as http;

import 'cloak_tag.dart';

class DuskFetch extends http.BaseClient {
  DuskFetch();

  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['User-Agent'] = CloakTag.stamp;
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

final DuskFetch duskFetch = DuskFetch();
