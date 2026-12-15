import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/home_nav.dart';

void main() {
  group('member', () {
    const nav = HomeNav(hasAdminAccess: false);

    test('web tabs are Home, Directory, Updates, Feedback', () {
      expect(
        nav.webTabs,
        [
          HomeNavTab.home,
          HomeNavTab.directory,
          HomeNavTab.updates,
          HomeNavTab.feedback,
        ],
      );
    });

    test('mobile tabs are Home, Directory, Updates', () {
      expect(
        nav.mobileTabs,
        [HomeNavTab.home, HomeNavTab.directory, HomeNavTab.updates],
      );
    });

    test('cannot post or open Admin', () {
      expect(nav.canPost, isFalse);
      expect(nav.webTabs, isNot(contains(HomeNavTab.admin)));
      expect(nav.mobileTabs, isNot(contains(HomeNavTab.post)));
    });

    test('does not show Create Post on the Updates tab', () {
      expect(nav.showCreatePostOnWeb(2), isFalse);
    });

    test('web index 1 is Directory, 2 is Updates, and 3 is Feedback', () {
      expect(nav.webTabAt(0), HomeNavTab.home);
      expect(nav.webTitle(0), 'Home');
      expect(nav.webTabAt(1), HomeNavTab.directory);
      expect(nav.webTabAt(2), HomeNavTab.updates);
      expect(nav.webTitle(2), 'Updates');
      expect(nav.webTabAt(3), HomeNavTab.feedback);
      expect(nav.webTitle(3), 'Feedback');
    });
  });

  group('admin', () {
    const nav = HomeNav(hasAdminAccess: true);

    test('web tabs keep Home, Directory, Updates, Feedback, Admin', () {
      expect(
        nav.webTabs,
        [
          HomeNavTab.home,
          HomeNavTab.directory,
          HomeNavTab.updates,
          HomeNavTab.feedback,
          HomeNavTab.admin,
        ],
      );
    });

    test('mobile tabs keep Home, Updates, Post, Directory', () {
      expect(
        nav.mobileTabs,
        [
          HomeNavTab.home,
          HomeNavTab.updates,
          HomeNavTab.post,
          HomeNavTab.directory,
        ],
      );
    });

    test('can post from the Updates tab on web', () {
      expect(nav.canPost, isTrue);
      expect(nav.showCreatePostOnWeb(2), isTrue);
      expect(nav.showCreatePostOnWeb(0), isFalse);
    });

    test('mobile index 2 is the Post action', () {
      expect(nav.isMobilePostTab(2), isTrue);
      expect(nav.isMobilePostTab(0), isFalse);
    });
  });
}
