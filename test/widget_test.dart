import 'package:flutter_test/flutter_test.dart';
import 'package:roostfall/core/catalog.dart';

void main() {
  test('Roostfall ships six night zones and five upgrades', () {
    expect(Catalog.zones.length, 6);
    expect(Catalog.upgrades.length, 5);
    expect(Catalog.chickens.length, 4);
    expect(Catalog.privacyUrl, contains('privacy-policy'));
    expect(Catalog.supportUrl, contains('support'));
  });
}
