enum HomeNavTab { directory, updates, post, admin }

/// Home tabs and posting access. Members see the Updates feed; only admins post.
class HomeNav {
  const HomeNav({required this.hasAdminAccess});

  final bool hasAdminAccess;

  bool get canPost => hasAdminAccess;

  List<HomeNavTab> get webTabs => hasAdminAccess
      ? const [HomeNavTab.directory, HomeNavTab.updates, HomeNavTab.admin]
      : const [HomeNavTab.directory, HomeNavTab.updates];

  List<HomeNavTab> get mobileTabs => hasAdminAccess
      ? const [HomeNavTab.updates, HomeNavTab.post, HomeNavTab.directory]
      : const [HomeNavTab.directory, HomeNavTab.updates];

  HomeNavTab webTabAt(int index) => _tabAt(webTabs, index);

  HomeNavTab mobileTabAt(int index) => _tabAt(mobileTabs, index);

  String webTitle(int index) => titleFor(webTabAt(index));

  String mobileTitle(int index) => titleFor(mobileTabAt(index));

  bool showCreatePostOnWeb(int selectedIndex) =>
      canPost && webTabAt(selectedIndex) == HomeNavTab.updates;

  bool isMobilePostTab(int index) =>
      canPost && mobileTabAt(index) == HomeNavTab.post;

  String titleFor(HomeNavTab tab) {
    switch (tab) {
      case HomeNavTab.directory:
        return 'Directory';
      case HomeNavTab.updates:
        return 'Updates';
      case HomeNavTab.post:
        return 'Post';
      case HomeNavTab.admin:
        return 'Admin Panel';
    }
  }

  HomeNavTab _tabAt(List<HomeNavTab> tabs, int index) {
    if (index < 0 || index >= tabs.length) {
      return tabs.first;
    }
    return tabs[index];
  }
}
