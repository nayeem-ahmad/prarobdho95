enum HomeNavTab { home, directory, updates, feedback, post, admin }

/// Home tabs and posting access. The post feed lives on Home; only admins post.
class HomeNav {
  const HomeNav({
    required this.hasAdminAccess,
    this.membersCanPost = false,
  });

  final bool hasAdminAccess;
  final bool membersCanPost;

  bool get canPost => hasAdminAccess || membersCanPost;

  List<HomeNavTab> get webTabs => hasAdminAccess
      ? const [
          HomeNavTab.home,
          HomeNavTab.directory,
          HomeNavTab.feedback,
          HomeNavTab.admin,
        ]
      : const [
          HomeNavTab.home,
          HomeNavTab.directory,
          HomeNavTab.feedback,
        ];

  List<HomeNavTab> get mobileTabs => canPost
      ? const [
          HomeNavTab.home,
          HomeNavTab.post,
          HomeNavTab.directory,
        ]
      : const [HomeNavTab.home, HomeNavTab.directory];

  HomeNavTab webTabAt(int index) => _tabAt(webTabs, index);

  HomeNavTab mobileTabAt(int index) => _tabAt(mobileTabs, index);

  int webIndexOf(HomeNavTab tab) {
    final index = webTabs.indexOf(tab);
    return index < 0 ? 0 : index;
  }

  int mobileIndexOf(HomeNavTab tab) {
    final index = mobileTabs.indexOf(tab);
    return index < 0 ? 0 : index;
  }

  String webTitle(int index) => titleFor(webTabAt(index));

  String mobileTitle(int index) => titleFor(mobileTabAt(index));

  bool showCreatePostOnWeb(int selectedIndex) =>
      canPost && webTabAt(selectedIndex) == HomeNavTab.home;

  bool isMobilePostTab(int index) =>
      canPost && mobileTabAt(index) == HomeNavTab.post;

  String titleFor(HomeNavTab tab) {
    switch (tab) {
      case HomeNavTab.home:
        return 'Home';
      case HomeNavTab.directory:
        return 'Directory';
      case HomeNavTab.updates:
        return 'Updates';
      case HomeNavTab.feedback:
        return 'Feedback';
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
