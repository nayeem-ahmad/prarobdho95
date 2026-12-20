import 'dart:async';

import 'package:flutter/material.dart';
import '../services/app_settings_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../services/notification_service.dart';
import '../utils/responsive_utils.dart';
import 'admin_screen.dart';
import 'community_home_screen.dart';
import 'directory_screen.dart';
import 'insights_screen.dart';
import 'updates_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'feedback_screen.dart';
import 'create_post_screen.dart';
import '../theme/app_theme.dart';
import '../models/conversation.dart';
import '../services/messaging_service.dart';
import '../app_navigator.dart';
import '../utils/app_paths.dart';
import '../utils/app_route.dart';
import '../utils/home_nav.dart';
import '../utils/messaging_launch.dart';
import '../widgets/call_listener.dart';
import '../widgets/copy_link_button.dart';
import '../services/presence_service.dart';
import 'messages_screen.dart';
import 'albums_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.path = AppPaths.home,
    this.onPathChanged,
  });

  final String path;
  final ValueChanged<String>? onPathChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Web: Home, Directory, Messages, Albums, Feedback, (Admin if groupAdmin+)
  // Mobile admin: Home, Post, Messages, Directory; Albums in profile menu
  // Mobile member: Home, Messages, Directory; Albums in profile menu
  int _selectedIndex = 0;
  bool _hasAdminAccess = false;
  bool _isAdmin = false;
  bool _membersCanPost = false;
  bool _messagingEnabled = true;
  bool _isLoading = true;
  int _unreadMessages = 0;
  StreamSubscription? _settingsSub;
  StreamSubscription? _inboxSub;
  final GlobalKey<DirectoryScreenState> _directoryKey =
      GlobalKey<DirectoryScreenState>();
  final GlobalKey<UpdatesScreenState> _updatesKey =
      GlobalKey<UpdatesScreenState>();

  HomeNav get _nav => HomeNav(
        hasAdminAccess: _hasAdminAccess,
        membersCanPost: _membersCanPost,
        messagingEnabled: _messagingEnabled,
      );

  bool get _pathDriven => widget.onPathChanged != null;

  int _currentIndex(BuildContext context) {
    if (!_pathDriven) {
      return _selectedIndex;
    }
    final tab = AppPaths.homeTabFor(widget.path);
    return ResponsiveUtils.useWebLayout(context)
        ? _nav.webIndexOf(tab)
        : _nav.mobileIndexOf(tab);
  }

  void _go(String path) {
    if (widget.onPathChanged != null) {
      widget.onPathChanged!(path);
      return;
    }
    setState(() {
      final tab = AppPaths.homeTabFor(path);
      _selectedIndex = ResponsiveUtils.useWebLayout(context)
          ? _nav.webIndexOf(tab)
          : _nav.mobileIndexOf(tab);
    });
  }

  void _openNotifications() {
    if (widget.onPathChanged != null) {
      widget.onPathChanged!(AppPaths.notifications);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    );
  }

  void _openFeedback() {
    if (widget.onPathChanged != null) {
      widget.onPathChanged!(AppPaths.feedback);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const FeedbackScreen(),
      ),
    );
  }

  void _openAlbums() {
    if (widget.onPathChanged != null) {
      widget.onPathChanged!(AppPaths.albums);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AlbumsScreen(),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
    MessagingLaunch.conversationId.addListener(_onMessagingLaunch);
    _settingsSub = AppSettingsService.watch().listen((settings) {
      if (!mounted) return;
      final wasEnabled = _messagingEnabled;
      setState(() {
        _membersCanPost = settings.membersCanPost;
        _messagingEnabled = settings.messagingEnabled;
      });
      if (wasEnabled != _messagingEnabled) {
        _listenInbox();
      }
      _bounceMessagesIfDisabled();
    });
    _listenInbox();
  }

  void _onMessagingLaunch() {
    final id = MessagingLaunch.conversationId.value;
    if (id == null) return;
    if (!_messagingEnabled) return;
    _go(AppPaths.conversation(id));
  }

  void _bounceMessagesIfDisabled() {
    if (_messagingEnabled) return;
    if (AppPaths.homeTabFor(widget.path) == HomeNavTab.messages) {
      _go(AppPaths.home);
    }
  }

  void _listenInbox() {
    _inboxSub?.cancel();
    _inboxSub = null;
    if (!_messagingEnabled) {
      if (_unreadMessages != 0) {
        setState(() => _unreadMessages = 0);
      }
      return;
    }
    final uid = FirebaseService.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    _inboxSub = MessagingService.watchInbox(uid).listen((items) {
      if (!mounted) return;
      final n = Conversation.unreadCount(items, uid);
      if (n != _unreadMessages) {
        setState(() => _unreadMessages = n);
      }
    });
  }

  Widget _messagesNavIcon({required bool selected}) {
    final icon = Icon(
      selected ? Icons.chat_bubble : Icons.chat_bubble_outline,
    );
    if (_unreadMessages <= 0) return icon;
    return Badge(
      label: Text(_unreadMessages > 99 ? '99+' : '$_unreadMessages'),
      child: icon,
    );
  }

  @override
  void dispose() {
    MessagingLaunch.conversationId.removeListener(_onMessagingLaunch);
    _settingsSub?.cancel();
    _inboxSub?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isLoading && oldWidget.path != widget.path) {
      _resolvePath(widget.path);
      _bounceMessagesIfDisabled();
    }
  }

  void _resolvePath(String path) {
    final resolved = AppPaths.resolveSignedIn(
      path,
      hasAdminAccess: _hasAdminAccess,
      isAdmin: _isAdmin,
      isSuperAdmin: _isSuperAdmin(),
      messagingEnabled: _messagingEnabled,
      canPost: _nav.canPost,
    );
    if (resolved == path) {
      return;
    }
    AppNavigator.replace(resolved);
    widget.onPathChanged?.call(resolved);
  }

  Future<void> _checkAdminAccess() async {
    final hasAccess =
        _isSuperAdmin() || await RoleService.isGroupAdmin();
    final isAdmin = _isSuperAdmin() || await RoleService.isAdmin();
    if (!mounted) {
      return;
    }
    setState(() {
      _hasAdminAccess = hasAccess;
      _isAdmin = isAdmin;
      _isLoading = false;
    });
    _resolvePath(widget.path);
    _bounceMessagesIfDisabled();
  }

  bool _isSuperAdmin() {
    final user = FirebaseService.currentUser;
    return user?.email?.toLowerCase() == 'nayeem.ahmad@gmail.com';
  }

  Widget _screenFor(HomeNavTab tab) {
    switch (tab) {
      case HomeNavTab.home:
      case HomeNavTab.updates:
        return CommunityHomeScreen(
          updatesKey: _updatesKey,
          canPost: _nav.canPost,
          onCreatePost: _showCreatePostModal,
          onSeeAllDirectory: () => _go(AppPaths.directory),
        );
      case HomeNavTab.directory:
        return DirectoryScreen(
          key: _directoryKey,
          selectedUserId: AppPaths.memberIdFrom(widget.path),
          selectedUserEdit: AppLocation.parse(widget.path).memberEdit,
          onSelectionChanged: (id, {bool edit = false}) {
            _go(
              id == null
                  ? AppPaths.directory
                  : AppPaths.member(id, edit: edit),
            );
          },
        );
      case HomeNavTab.messages:
        return MessagesScreen(
          messagingEnabled: _messagingEnabled,
          initialConversationId: AppPaths.conversationIdFrom(widget.path),
          onConversationChanged: (id) => _go(
            id == null ? AppPaths.messages : AppPaths.conversation(id),
          ),
        );
      case HomeNavTab.albums:
        return AlbumsScreen(
          embedded: ResponsiveUtils.useWebLayout(context),
          onClose: ResponsiveUtils.useWebLayout(context)
              ? null
              : () => _go(AppPaths.home),
          onOpenGallery: (id) => _go(AppPaths.album(id)),
        );
      case HomeNavTab.feedback:
        return FeedbackScreen(
          embedded: ResponsiveUtils.useWebLayout(context),
          onClose: ResponsiveUtils.useWebLayout(context)
              ? null
              : () => _go(AppPaths.home),
          highlightedId: AppPaths.feedbackIdFrom(widget.path),
          onHighlightChanged: (id) => _go(
            id == null ? AppPaths.feedback : AppPaths.feedbackItem(id),
          ),
        );
      case HomeNavTab.post:
        return const SizedBox();
      case HomeNavTab.admin:
        return const AdminScreen();
    }
  }

  List<Widget> _getMobileScreens() {
    return _nav.mobileTabs.map(_screenFor).toList();
  }

  Widget _getWebScreen(BuildContext context) {
    return _screenFor(_nav.webTabAt(_currentIndex(context)));
  }

  List<NavigationDestination> _getMobileDestinations() {
    return _nav.mobileTabs.map((tab) {
      switch (tab) {
        case HomeNavTab.home:
          return const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          );
        case HomeNavTab.updates:
          return const NavigationDestination(
            icon: Icon(Icons.campaign_rounded),
            label: 'Updates',
          );
        case HomeNavTab.post:
          return const NavigationDestination(
            icon: Icon(Icons.add_circle, size: 32),
            label: 'Post',
          );
        case HomeNavTab.directory:
          return const NavigationDestination(
            icon: Icon(Icons.people),
            label: 'Directory',
          );
        case HomeNavTab.messages:
          return NavigationDestination(
            icon: _messagesNavIcon(selected: false),
            selectedIcon: _messagesNavIcon(selected: true),
            label: 'Messages',
          );
        case HomeNavTab.albums:
          return const NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library),
            label: 'Albums',
          );
        case HomeNavTab.feedback:
          return const NavigationDestination(
            icon: Icon(Icons.feedback_outlined),
            selectedIcon: Icon(Icons.feedback),
            label: 'Feedback',
          );
        case HomeNavTab.admin:
          return const NavigationDestination(
            icon: Icon(Icons.admin_panel_settings),
            label: 'Admin',
          );
      }
    }).toList();
  }

  List<NavigationRailDestination> _getWebNavDestinations() {
    return _nav.webTabs.map((tab) {
      switch (tab) {
        case HomeNavTab.home:
          return const NavigationRailDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: Text('Home'),
          );
        case HomeNavTab.directory:
          return const NavigationRailDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: Text('Directory'),
          );
        case HomeNavTab.messages:
          return NavigationRailDestination(
            icon: _messagesNavIcon(selected: false),
            selectedIcon: _messagesNavIcon(selected: true),
            label: const Text('Messages'),
          );
        case HomeNavTab.updates:
          return const NavigationRailDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign_rounded),
            label: Text('Updates'),
          );
        case HomeNavTab.albums:
          return const NavigationRailDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library),
            label: Text('Albums'),
          );
        case HomeNavTab.feedback:
          return const NavigationRailDestination(
            icon: Icon(Icons.feedback_outlined),
            selectedIcon: Icon(Icons.feedback),
            label: Text('Feedback'),
          );
        case HomeNavTab.admin:
          return const NavigationRailDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings),
            label: Text('Admin'),
          );
        case HomeNavTab.post:
          return const NavigationRailDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: Text('Post'),
          );
      }
    }).toList();
  }

  String _getAppBarTitle(BuildContext context, bool isWeb) {
    final index = _currentIndex(context);
    return isWeb ? _nav.webTitle(index) : _nav.mobileTitle(index);
  }

  void _onMobileItemTapped(int index) {
    if (_nav.isMobilePostTab(index)) {
      if (_pathDriven) {
        _go(AppPaths.compose);
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const CreatePostScreen(),
        ),
      ).then((success) {
        if (success == true) {
          _go(AppPaths.home);
          _updatesKey.currentState?.reload();
        }
      });
      return;
    }

    _go(AppPaths.pathForHomeTab(_nav.mobileTabAt(index)));
  }

  void _onWebItemTapped(int index) {
    _go(AppPaths.pathForHomeTab(_nav.webTabAt(index)));
  }

  void _showCreatePostModal() {
    if (_pathDriven) {
      _go(AppPaths.compose);
      return;
    }
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
          child: const CreatePostScreen(isModal: true),
        ),
      ),
    ).then((success) {
      if (success == true) {
        _go(AppPaths.home);
        _updatesKey.currentState?.reload();
      }
    });
  }

  void _showProfileMenu(BuildContext context) {
    final user = FirebaseService.currentUser;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        MediaQuery.of(context).size.width - 50,
        kToolbarHeight + 10,
        10,
        0,
      ),
      items: [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: colorScheme.primaryContainer,
                    backgroundImage: user?.photoURL != null
                        ? NetworkImage(user!.photoURL!)
                        : null,
                    child: user?.photoURL == null
                        ? Text(
                            (user?.displayName ?? 'U')[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 18,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'User',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user?.email ?? '',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(),
            ],
          ),
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.person_outline_rounded, size: 20),
              SizedBox(width: 12),
              Text('My Profile'),
            ],
          ),
          onTap: () {
            Future.delayed(Duration.zero, () {
              if (_pathDriven) {
                _go(AppPaths.profile);
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            });
          },
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.logout, size: 20, color: Colors.red),
              SizedBox(width: 12),
              Text('Logout', style: TextStyle(color: Colors.red)),
            ],
          ),
          onTap: () {
            Future.delayed(Duration.zero, () {
              _showLogoutConfirmation(context);
            });
          },
        ),
      ],
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              await FirebaseService.signOut();
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebLayout(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final index = _currentIndex(context);
    
    return Scaffold(
      body: Column(
        children: [
          // Top header bar with Prarobdho 95 branding
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
            ),
            child: Row(
              children: [
                // Prarobdho 95 logo/title - clickable to go home
                InkWell(
                  onTap: () => _go(AppPaths.home),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              'P95',
                              style: TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Prarobdho 95',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                if (_nav.showCreatePostOnWeb(index))
                  TextButton.icon(
                    onPressed: _showCreatePostModal,
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text('Create Post', style: TextStyle(color: Colors.white)),
                  ),
                CopyLinkButton(path: widget.path, color: Colors.white),
                // Notification bell icon with badge
                IconButton(
                  icon: StreamBuilder<int>(
                    stream: NotificationService.getUnreadCountStream(
                      FirebaseService.currentUser?.uid ?? '',
                    ),
                    builder: (context, snapshot) {
                      final unreadCount = snapshot.data ?? 0;
                      return Stack(
                        children: [
                          const Icon(Icons.notifications_outlined, color: Colors.white),
                          if (unreadCount > 0)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: colorScheme.error,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  unreadCount > 99 ? '99+' : unreadCount.toString(),
                                  style: TextStyle(
                                    color: colorScheme.onError,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  onPressed: _openNotifications,
                  tooltip: 'Notifications',
                ),
                const SizedBox(width: 8),
                // Profile dropdown
                GestureDetector(
                  onTap: () => _showProfileMenu(context),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundImage: FirebaseService.currentUser?.photoURL != null
                        ? NetworkImage(FirebaseService.currentUser!.photoURL!)
                        : null,
                    child: FirebaseService.currentUser?.photoURL == null
                        ? Text(
                            (FirebaseService.currentUser?.displayName ?? 'U')[0]
                                .toUpperCase(),
                            style: const TextStyle(fontSize: 16),
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
          // Main content area
          Expanded(
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: _onWebItemTapped,
                  labelType: NavigationRailLabelType.all,
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: IconButton(
                          icon: const Icon(Icons.logout, color: Colors.red),
                          tooltip: 'Logout',
                          onPressed: () => _showLogoutConfirmation(context),
                        ),
                      ),
                    ),
                  ),
                  destinations: _getWebNavDestinations(),
                ),
                const VerticalDivider(thickness: 1, width: 1),
                // Page content with title
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Page title bar
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _getPageIcon(context),
                              color: AppTheme.primaryColor,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _getAppBarTitle(context, true),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Page content
                      Expanded(
                        child: _getWebScreen(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getPageIcon(BuildContext context) {
    switch (_nav.webTabAt(_currentIndex(context))) {
      case HomeNavTab.home:
        return Icons.home;
      case HomeNavTab.directory:
        return Icons.people;
      case HomeNavTab.messages:
        return Icons.chat_bubble;
      case HomeNavTab.updates:
        return Icons.campaign_rounded;
      case HomeNavTab.albums:
        return Icons.photo_library;
      case HomeNavTab.feedback:
        return Icons.feedback;
      case HomeNavTab.admin:
        return Icons.admin_panel_settings;
      case HomeNavTab.post:
        return Icons.add_circle;
    }
  }

  Widget _buildMobileLayout(BuildContext context) {
    if (AppPaths.homeTabFor(widget.path) == HomeNavTab.feedback) {
      return _screenFor(HomeNavTab.feedback);
    }
    if (AppPaths.homeTabFor(widget.path) == HomeNavTab.albums) {
      return _screenFor(HomeNavTab.albums);
    }

    final colorScheme = Theme.of(context).colorScheme;
    final screens = _getMobileScreens();
    final destinations = _getMobileDestinations();
    final index = _currentIndex(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle(context, false)),
        actions: [
          // Notification bell icon with badge
          IconButton(
            icon: StreamBuilder<int>(
              stream: NotificationService.getUnreadCountStream(
                FirebaseService.currentUser?.uid ?? '',
              ),
              builder: (context, snapshot) {
                final unreadCount = snapshot.data ?? 0;
                return Stack(
                  children: [
                    const Icon(Icons.notifications),
                    if (unreadCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: colorScheme.error,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            unreadCount > 99 ? '99+' : unreadCount.toString(),
                            style: TextStyle(
                              color: colorScheme.onError,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            onPressed: _openNotifications,
            tooltip: 'Notifications',
          ),
          // Profile dropdown (with Insights, Admin, Logout for mobile)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () => _showMobileProfileMenu(context),
              child: CircleAvatar(
                radius: 18,
                backgroundImage: FirebaseService.currentUser?.photoURL != null
                    ? NetworkImage(FirebaseService.currentUser!.photoURL!)
                    : null,
                child: FirebaseService.currentUser?.photoURL == null
                    ? Text(
                        (FirebaseService.currentUser?.displayName ?? 'U')[0]
                            .toUpperCase(),
                        style: const TextStyle(fontSize: 16),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
      body: screens[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _onMobileItemTapped,
        destinations: destinations,
      ),
    );
  }

  void _showMobileProfileMenu(BuildContext context) {
    final user = FirebaseService.currentUser;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        MediaQuery.of(context).size.width - 50,
        kToolbarHeight + 10,
        10,
        0,
      ),
      items: [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: colorScheme.primaryContainer,
                    backgroundImage: user?.photoURL != null
                        ? NetworkImage(user!.photoURL!)
                        : null,
                    child: user?.photoURL == null
                        ? Text(
                            (user?.displayName ?? 'U')[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 18,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'User',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user?.email ?? '',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(),
            ],
          ),
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.person_outline_rounded, size: 20),
              SizedBox(width: 12),
              Text('My Profile'),
            ],
          ),
          onTap: () {
            Future.delayed(Duration.zero, () {
              if (_pathDriven) {
                _go(AppPaths.profile);
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            });
          },
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.photo_library_outlined, size: 20),
              SizedBox(width: 12),
              Text('Albums'),
            ],
          ),
          onTap: () {
            Future.delayed(Duration.zero, _openAlbums);
          },
        ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.feedback_outlined, size: 20),
              SizedBox(width: 12),
              Text('Feedback'),
            ],
          ),
          onTap: () {
            Future.delayed(Duration.zero, _openFeedback);
          },
        ),
        if (_hasAdminAccess)
          PopupMenuItem(
            child: const Row(
              children: [
                Icon(Icons.insights, size: 20),
                SizedBox(width: 12),
                Text('Insights'),
              ],
            ),
            onTap: () {
              Future.delayed(Duration.zero, () {
                if (_pathDriven) {
                  _go(AppPaths.insights);
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => InsightsScreen(
                      onDepartmentSelected: (department) {
                        Navigator.pop(context);
                        _go(AppPaths.directory);
                        _directoryKey.currentState?.applyDepartmentFilter(department);
                      },
                      onHallSelected: (hall) {
                        Navigator.pop(context);
                        _go(AppPaths.directory);
                        _directoryKey.currentState?.applyHallFilter(hall);
                      },
                      onProfessionSelected: (profession) {
                        Navigator.pop(context);
                        _go(AppPaths.directory);
                        _directoryKey.currentState?.applyProfessionFilter(profession);
                      },
                      onDistrictSelected: (district) {
                        Navigator.pop(context);
                        _go(AppPaths.directory);
                        _directoryKey.currentState?.applyDistrictFilter(district);
                      },
                      onCountrySelected: (country) {
                        Navigator.pop(context);
                        _go(AppPaths.directory);
                        _directoryKey.currentState?.applyCountryFilter(country);
                      },
                      onBloodGroupSelected: (bloodGroup) {
                        Navigator.pop(context);
                        _go(AppPaths.directory);
                        _directoryKey.currentState?.applyBloodGroupFilter(bloodGroup);
                      },
                    ),
                  ),
                );
              });
            },
          ),
        if (_hasAdminAccess)
          PopupMenuItem(
            child: const Row(
              children: [
                Icon(Icons.admin_panel_settings, size: 20, color: Colors.blue),
                SizedBox(width: 12),
                Text('Admin Panel'),
              ],
            ),
            onTap: () {
              Future.delayed(Duration.zero, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminScreen(),
                  ),
                );
              });
            },
          ),
        PopupMenuItem(
          child: const Row(
            children: [
              Icon(Icons.logout, size: 20, color: Colors.red),
              SizedBox(width: 12),
              Text('Logout', style: TextStyle(color: Colors.red)),
            ],
          ),
          onTap: () {
            Future.delayed(Duration.zero, () {
              _showLogoutConfirmation(context);
            });
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Widget child;
    if (_isLoading) {
      child = Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: colorScheme.primary,
          ),
        ),
      );
    } else if (ResponsiveUtils.useWebLayout(context)) {
      child = _buildWebLayout(context);
    } else {
      child = _buildMobileLayout(context);
    }

    return PresenceHost(child: CallListener(child: child));
  }
}
