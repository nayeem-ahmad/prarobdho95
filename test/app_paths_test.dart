import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/app_paths.dart';
import 'package:prarobdho95/utils/app_route.dart';
import 'package:prarobdho95/utils/home_nav.dart';

void main() {
  test('normalizes trailing slashes, query, and empty path', () {
    expect(AppPaths.normalize('/updates/'), AppPaths.updates);
    expect(AppPaths.normalize('/updates?x=1'), AppPaths.updates);
    expect(AppPaths.normalize('/directory'), AppPaths.directory);
    expect(AppPaths.normalize(''), AppPaths.home);
  });

  test('signed-in members can open Notifications and Feedback', () {
    expect(
      AppPaths.resolveSignedIn('/updates', hasAdminAccess: false),
      AppPaths.home,
    );
    expect(
      AppPaths.resolveSignedIn('/notifications', hasAdminAccess: false),
      AppPaths.notifications,
    );
    expect(
      AppPaths.resolveSignedIn('/feedback', hasAdminAccess: false),
      AppPaths.feedback,
    );
    expect(
      AppPaths.resolveSignedIn('/messages', hasAdminAccess: false),
      AppPaths.messages,
    );
    expect(
      AppPaths.resolveSignedIn('/albums', hasAdminAccess: false),
      AppPaths.albums,
    );
    expect(
      AppPaths.resolveSignedIn('/memories', hasAdminAccess: false),
      AppPaths.albums,
    );
    expect(
      AppPaths.resolveSignedIn('/suggestions', hasAdminAccess: false),
      AppPaths.feedback,
    );
  });

  test('feedback is a home tab; notifications stay an overlay', () {
    expect(AppPaths.homeTabFor('/feedback'), HomeNavTab.feedback);
    expect(AppPaths.pathForHomeTab(HomeNavTab.feedback), AppPaths.feedback);
    expect(AppPaths.homeTabFor('/messages'), HomeNavTab.messages);
    expect(AppPaths.pathForHomeTab(HomeNavTab.messages), AppPaths.messages);
    expect(AppPaths.homeTabFor('/albums'), HomeNavTab.albums);
    expect(AppPaths.pathForHomeTab(HomeNavTab.albums), AppPaths.albums);
    expect(AppPaths.homeTabFor('/memories'), HomeNavTab.albums);
    expect(AppPaths.keepsHomePath('/messages'), isFalse);
    expect(AppPaths.keepsHomePath('/feedback'), isFalse);
    expect(AppPaths.keepsHomePath('/notifications'), isTrue);
    expect(AppPaths.keepsHomePath('/directory'), isFalse);
  });

  test('signed-in members are sent from Admin to Home', () {
    expect(
      AppPaths.resolveSignedIn('/admin', hasAdminAccess: false),
      AppPaths.home,
    );
  });

  test('admins keep Admin', () {
    expect(
      AppPaths.resolveSignedIn('/admin', hasAdminAccess: true),
      AppPaths.admin,
    );
  });

  test('unknown paths go to Home', () {
    expect(
      AppPaths.resolveSignedIn('/not-a-page', hasAdminAccess: true),
      AppPaths.home,
    );
  });

  test('post path encodes and round-trips the Firestore id', () {
    expect(AppPaths.post('abc123'), '/posts/abc123');
    expect(AppPaths.postIdFrom('/posts/abc123'), 'abc123');
    expect(AppPaths.postIdFrom('/posts/abc123/'), 'abc123');
    expect(AppPaths.postIdFrom('/posts/a%2Fb'), 'a/b');
    expect(AppPaths.postIdFrom('/posts/'), isNull);
    expect(AppPaths.postIdFrom('/posts'), isNull);
    expect(AppPaths.postIdFrom('/posts/a/b'), isNull);
    expect(AppPaths.postIdFrom('/directory'), isNull);
  });

  test('signed-in members keep a post URL', () {
    expect(
      AppPaths.resolveSignedIn('/posts/abc123', hasAdminAccess: false),
      '/posts/abc123',
    );
    expect(
      AppPaths.resolveSignedIn('/posts/abc123', hasAdminAccess: true),
      '/posts/abc123',
    );
    expect(
      AppPaths.resolveSignedIn('/posts/a/b', hasAdminAccess: true),
      AppPaths.home,
    );
  });

  test('a post URL is the Home tab', () {
    expect(AppPaths.homeTabFor('/posts/abc123'), HomeNavTab.home);
    expect(AppPaths.keepsHomePath('/posts/abc123'), isFalse);
  });

  test('home tab paths round-trip on web', () {
    expect(AppPaths.homeTabFor('/'), HomeNavTab.home);
    expect(AppPaths.homeTabFor('/directory'), HomeNavTab.directory);
    expect(AppPaths.homeTabFor('/messages'), HomeNavTab.messages);
    expect(AppPaths.pathForHomeTab(HomeNavTab.messages), AppPaths.messages);
    expect(AppPaths.homeTabFor('/updates'), HomeNavTab.home);
    expect(AppPaths.homeTabFor('/admin'), HomeNavTab.admin);
    expect(AppPaths.pathForHomeTab(HomeNavTab.home), AppPaths.home);
    expect(AppPaths.pathForHomeTab(HomeNavTab.directory), AppPaths.directory);
    expect(AppPaths.pathForHomeTab(HomeNavTab.updates), AppPaths.home);
    expect(AppPaths.pathForHomeTab(HomeNavTab.admin), AppPaths.admin);
  });

  test('old Updates URL is Home for members and admins', () {
    expect(
      const HomeNav(hasAdminAccess: false).webIndexOf(HomeNavTab.updates),
      0,
    );
    expect(
      const HomeNav(hasAdminAccess: true).webIndexOf(HomeNavTab.updates),
      0,
    );
  });

  test('member path round-trips', () {
    expect(AppPaths.member('abc'), '/directory/abc');
    expect(AppPaths.member('a/b', edit: true), '/directory/a%2Fb/edit');
    expect(AppLocation.parse('/directory/abc').memberId, 'abc');
    expect(AppLocation.parse('/directory/a%2Fb/edit').memberEdit, isTrue);
  });

  test('album media path round-trips', () {
    expect(AppPaths.albumMedia('g1', 'm1'), '/albums/g1/media/m1');
    final loc = AppLocation.parse('/albums/g1/media/m1');
    expect(loc.albumId, 'g1');
    expect(loc.mediaId, 'm1');
    expect(loc.overlay, AppOverlay.albumMedia);
  });

  test('admin aliases resolve', () {
    expect(
      AppPaths.resolveSignedIn(
        '/admin-import',
        hasAdminAccess: true,
        isSuperAdmin: true,
      ),
      '/admin/import',
    );
    expect(
      AppPaths.resolveSignedIn(
        '/clear-data',
        hasAdminAccess: true,
        isSuperAdmin: true,
      ),
      '/admin/clear',
    );
  });

  test('photo swipe keeps a stable overlay page key', () {
    expect(
      AppLocation.parse('/albums/g1/media/m1').albumMediaPageKey,
      'album-media-g1',
    );
    expect(
      AppLocation.parse('/albums/g1/media/m1').albumMediaPageKey,
      AppLocation.parse('/albums/g1/media/m2').albumMediaPageKey,
    );
  });

  test('groupAdmin settings location has no admin overlay', () {
    final loc = AppLocation.parse('/admin/settings').resolveSignedIn(
      hasAdminAccess: true,
      isAdmin: false,
    );
    expect(loc.path, '/admin');
    expect(loc.overlay, AppOverlay.none);
  });

  test('tabPath strips overlays for Home', () {
    expect(AppLocation.parse('/albums/g1/media/m1').tabPath, '/albums');
    expect(AppLocation.parse('/admin/members').tabPath, '/admin');
    expect(AppLocation.parse('/directory/u1').tabPath, '/directory/u1');
    expect(AppLocation.parse('/posts/x').tabPath, '/');
    expect(AppLocation.parse('/profile').keepsHomeTab, isTrue);
  });

  test('parentPath walks one level up', () {
    expect(
      AppLocation.parse('/albums/g1/media/m1').parentPath,
      '/albums/g1',
    );
    expect(AppLocation.parse('/albums/g1').parentPath, '/albums');
    expect(AppLocation.parse('/admin/settings').parentPath, '/admin');
    expect(AppLocation.parse('/posts/x').parentPath, '/');
    expect(AppLocation.parse('/directory/u1').parentPath, '/directory');
    expect(AppLocation.parse('/messages/batch').parentPath, '/messages');
    expect(AppLocation.parse('/feedback/f1').parentPath, '/feedback');
  });

  test('access redirects', () {
    expect(
      AppPaths.resolveSignedIn('/admin/settings', hasAdminAccess: false),
      '/',
    );
    expect(
      AppPaths.resolveSignedIn(
        '/admin/settings',
        hasAdminAccess: true,
        isAdmin: false,
      ),
      '/admin',
    );
    expect(
      AppPaths.resolveSignedIn(
        '/admin/members',
        hasAdminAccess: true,
        isAdmin: false,
      ),
      '/admin/members',
    );
    expect(
      AppPaths.resolveSignedIn(
        '/messages/batch',
        hasAdminAccess: false,
        messagingEnabled: false,
      ),
      '/',
    );
    expect(
      AppPaths.resolveSignedIn(
        '/compose',
        hasAdminAccess: false,
        canPost: false,
      ),
      '/',
    );
    expect(
      AppPaths.resolveSignedIn('/insights', hasAdminAccess: false),
      '/directory',
    );
  });
}
