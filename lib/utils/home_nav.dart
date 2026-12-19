enum HomeNavTab { home, directory, messages, updates, albums, feedback, post, admin }

/// Home tabs and posting access. The post feed lives on Home; only admins post.
class HomeNav {
  const HomeNav({
    required this.hasAdminAccess,
    this.membersCanPost = false,
    this.messagingEnabled = true,
  });

  final bool hasAdminAccess;
  final bool membersCanPost;
  final bool messagingEnabled;

  bool get canPost => hasAdminAccess || membersCanPost;

  List<HomeNavTab> get webTabs => [
        HomeNavTab.home,
        HomeNavTab.directory,
        if (messagingEnabled) HomeNavTab.messages,
        HomeNavTab.albums,
        HomeNavTab.feedback,
        if (hasAdminAccess) HomeNavTab.admin,
      ];

  List<HomeNavTab> get mobileTabs => canPost
      ? [
          HomeNavTab.home,
          HomeNavTab.post,
          if (messagingEnabled) HomeNavTab.messages,
          HomeNavTab.directory,
        ]
      : [
          HomeNavTab.home,
          if (messagingEnabled) HomeNavTab.messages,
          HomeNavTab.directory,
        ];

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
      case HomeNavTab.messages:
        return 'Messages';
      case HomeNavTab.updates:
        return 'Updates';
      case HomeNavTab.albums:
        return 'Albums';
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
