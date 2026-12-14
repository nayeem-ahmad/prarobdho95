import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/app_paths.dart';
import 'package:prarobdho95/utils/home_nav.dart';

void main() {
  test('normalizes trailing slashes, query, and empty path', () {
    expect(AppPaths.normalize('/updates/'), AppPaths.updates);
    expect(AppPaths.normalize('/updates?x=1'), AppPaths.updates);
    expect(AppPaths.normalize('/directory'), AppPaths.directory);
    expect(AppPaths.normalize(''), AppPaths.home);
  });

  test('signed-in members can open Updates, Notifications, and Suggestions', () {
    expect(
      AppPaths.resolveSignedIn('/updates', hasAdminAccess: false),
      AppPaths.updates,
    );
    expect(
      AppPaths.resolveSignedIn('/notifications', hasAdminAccess: false),
      AppPaths.notifications,
    );
    expect(
      AppPaths.resolveSignedIn('/suggestions', hasAdminAccess: false),
      AppPaths.suggestions,
    );
  });

  test('suggestions is a signed-in overlay like notifications', () {
    expect(AppPaths.showsSuggestions('/suggestions'), isTrue);
    expect(AppPaths.showsSuggestions('/suggestions/'), isTrue);
    expect(AppPaths.showsSuggestions('/notifications'), isFalse);
    expect(AppPaths.keepsHomePath('/suggestions'), isTrue);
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

  test('home tab paths round-trip on web', () {
    expect(AppPaths.homeTabFor('/'), HomeNavTab.home);
    expect(AppPaths.homeTabFor('/directory'), HomeNavTab.directory);
    expect(AppPaths.homeTabFor('/updates'), HomeNavTab.updates);
    expect(AppPaths.homeTabFor('/admin'), HomeNavTab.admin);
    expect(AppPaths.pathForHomeTab(HomeNavTab.home), AppPaths.home);
    expect(AppPaths.pathForHomeTab(HomeNavTab.directory), AppPaths.directory);
    expect(AppPaths.pathForHomeTab(HomeNavTab.updates), AppPaths.updates);
    expect(AppPaths.pathForHomeTab(HomeNavTab.admin), AppPaths.admin);
  });

  test('web index for Updates is 2 for members and admins', () {
    expect(
      const HomeNav(hasAdminAccess: false).webIndexOf(HomeNavTab.updates),
      2,
    );
    expect(
      const HomeNav(hasAdminAccess: true).webIndexOf(HomeNavTab.updates),
      2,
    );
  });
}
