import 'nest_box.dart';

class FrostTap {
  FrostTap._();

  static Future<String?> take(NestBox nest) => nest.takeParkedHref();
}
