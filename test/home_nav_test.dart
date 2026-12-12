import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/home_nav.dart';

void main() {
  group('member', () {
    const nav = HomeNav(hasAdminAccess: false);

    test('web tabs are Directory then Updates', () {
      expect(nav.webTabs, [HomeNavTab.directory, HomeNavTab.updates]);
    });

    test('mobile tabs are Directory then Updates', () {
      expect(nav.mobileTabs, [HomeNavTab.directory, HomeNavTab.updates]);
    });

    test('cannot post or open Admin', () {
      expect(nav.canPost, isFalse);
      expect(nav.webTabs, isNot(contains(HomeNavTab.admin)));
      expect(nav.mobileTabs, isNot(contains(HomeNavTab.post)));
    });

    test('does not show Create Post on the Updates tab', () {
      expect(nav.showCreatePostOnWeb(1), isFalse);
    });

    test('web index 1 is the Updates feed', () {
      expect(nav.webTabAt(1), HomeNavTab.updates);
      expect(nav.webTitle(1), 'Updates');
    });
  });

  group('admin', () {
    const nav = HomeNav(hasAdminAccess: true);

    test('web tabs keep Directory, Updates, Admin', () {
      expect(
        nav.webTabs,
        [HomeNavTab.directory, HomeNavTab.updates, HomeNavTab.admin],
      );
    });

    test('mobile tabs keep Updates, Post, Directory', () {
      expect(
        nav.mobileTabs,
        [HomeNavTab.updates, HomeNavTab.post, HomeNavTab.directory],
      );
    });

    test('can post from the Updates tab on web', () {
      expect(nav.canPost, isTrue);
      expect(nav.showCreatePostOnWeb(1), isTrue);
      expect(nav.showCreatePostOnWeb(0), isFalse);
    });

    test('mobile index 1 is the Post action', () {
      expect(nav.isMobilePostTab(1), isTrue);
      expect(nav.isMobilePostTab(0), isFalse);
    });
  });
}
