import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/home_nav.dart';

void main() {
  group('member', () {
    const nav = HomeNav(hasAdminAccess: false);

    test('web tabs are Home, Directory, Messages, Albums, Feedback', () {
      expect(
        nav.webTabs,
        [
          HomeNavTab.home,
          HomeNavTab.directory,
          HomeNavTab.messages,
          HomeNavTab.albums,
          HomeNavTab.feedback,
        ],
      );
    });

    test('mobile tabs are Home, Messages, Directory', () {
      expect(
        nav.mobileTabs,
        [HomeNavTab.home, HomeNavTab.messages, HomeNavTab.directory],
      );
    });

    test('cannot post or open Admin', () {
      expect(nav.canPost, isFalse);
      expect(nav.webTabs, isNot(contains(HomeNavTab.admin)));
      expect(nav.mobileTabs, isNot(contains(HomeNavTab.post)));
    });

    test('does not show Create Post on Home', () {
      expect(nav.showCreatePostOnWeb(0), isFalse);
    });

    test('web index 1 is Directory and 2 is Messages', () {
      expect(nav.webTabAt(0), HomeNavTab.home);
      expect(nav.webTitle(0), 'Home');
      expect(nav.webTabAt(1), HomeNavTab.directory);
      expect(nav.webTabAt(2), HomeNavTab.messages);
      expect(nav.webTitle(2), 'Messages');
      expect(nav.webTabAt(3), HomeNavTab.albums);
      expect(nav.webTitle(3), 'Albums');
      expect(nav.webTabAt(4), HomeNavTab.feedback);
    });

    test('Albums is a web tab and not a mobile tab', () {
      expect(nav.webTabs, contains(HomeNavTab.albums));
      expect(nav.mobileTabs, isNot(contains(HomeNavTab.albums)));
      expect(nav.mobileIndexOf(HomeNavTab.albums), 0);
    });

    test('Updates is not a tab and indexes as Home', () {
      expect(nav.webTabs, isNot(contains(HomeNavTab.updates)));
      expect(nav.mobileTabs, isNot(contains(HomeNavTab.updates)));
      expect(nav.webIndexOf(HomeNavTab.updates), 0);
      expect(nav.mobileIndexOf(HomeNavTab.updates), 0);
    });
  });

  group('admin', () {
    const nav = HomeNav(hasAdminAccess: true);

    test('web tabs keep Home, Directory, Messages, Albums, Feedback, Admin', () {
      expect(
        nav.webTabs,
        [
          HomeNavTab.home,
          HomeNavTab.directory,
          HomeNavTab.messages,
          HomeNavTab.albums,
          HomeNavTab.feedback,
          HomeNavTab.admin,
        ],
      );
    });

    test('mobile tabs keep Home, Post, Messages, Directory', () {
      expect(
        nav.mobileTabs,
        [
          HomeNavTab.home,
          HomeNavTab.post,
          HomeNavTab.messages,
          HomeNavTab.directory,
        ],
      );
    });

    test('can post from the Home tab on web', () {
      expect(nav.canPost, isTrue);
      expect(nav.showCreatePostOnWeb(0), isTrue);
      expect(nav.showCreatePostOnWeb(1), isFalse);
      expect(nav.showCreatePostOnWeb(2), isFalse);
      expect(nav.showCreatePostOnWeb(3), isFalse);
      expect(nav.showCreatePostOnWeb(4), isFalse);
      expect(nav.showCreatePostOnWeb(5), isFalse);
    });

    test('mobile index 1 is the Post action', () {
      expect(nav.isMobilePostTab(1), isTrue);
      expect(nav.isMobilePostTab(0), isFalse);
    });
  });

  group('member with posting enabled', () {
    const nav = HomeNav(hasAdminAccess: false, membersCanPost: true);

    test('can post from Home without an Admin tab', () {
      expect(nav.canPost, isTrue);
      expect(nav.showCreatePostOnWeb(0), isTrue);
      expect(nav.webTabs, isNot(contains(HomeNavTab.admin)));
      expect(nav.mobileTabs, contains(HomeNavTab.post));
      expect(nav.isMobilePostTab(1), isTrue);
    });
  });

  group('messaging off', () {
    const nav = HomeNav(hasAdminAccess: false, messagingEnabled: false);

    test('omits Messages from web and mobile', () {
      expect(
        nav.webTabs,
        [
          HomeNavTab.home,
          HomeNavTab.directory,
          HomeNavTab.albums,
          HomeNavTab.feedback,
        ],
      );
      expect(
        nav.mobileTabs,
        [HomeNavTab.home, HomeNavTab.directory],
      );
    });
  });
}
