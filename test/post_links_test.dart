import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/post_links.dart';

void main() {
  test('share URL uses prarobdho95.org and the post path', () {
    expect(
      PostLinks.shareUrl('abc123'),
      'https://prarobdho95.org/posts/abc123',
    );
  });
}
