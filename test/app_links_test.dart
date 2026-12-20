import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/app_links.dart';

void main() {
  test('url prefixes the canonical origin', () {
    expect(
      AppLinks.url('/directory/abc'),
      'https://prarobdho95.org/directory/abc',
    );
  });
}
