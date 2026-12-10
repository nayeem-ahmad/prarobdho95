import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../services/notification_service.dart';
import '../utils/responsive_utils.dart';
import 'admin_screen.dart';
import 'directory_screen.dart';
import 'insights_screen.dart';
import 'updates_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'create_post_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/call_listener.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Web (admin): 0=Directory, 1=Updates, 2=Admin
  // Web (member): 0=Directory
  // Mobile (admin): 0=Updates, 1=Post, 2=Directory
  // Mobile (member): 0=Directory
  int _selectedIndex = 0;
  bool _hasAdminAccess = false;
  bool _isLoading = true;
  final GlobalKey<DirectoryScreenState> _directoryKey = GlobalKey<DirectoryScreenState>();

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
  }

  Future<void> _checkAdminAccess() async {
    // Check if user is superadmin by email (backward compatibility)
    if (_isSuperAdmin()) {
      setState(() {
        _hasAdminAccess = true;
        _isLoading = false;
      });
      return;
    }
    
    // Check role-based access
    final hasAccess = await RoleService.isGroupAdmin();
    setState(() {
      _hasAdminAccess = hasAccess;
      _isLoading = false;
    });
  }

  bool _isSuperAdmin() {
    final user = FirebaseService.currentUser;
    return user?.email?.toLowerCase() == 'nayeem.ahmad@gmail.com';
  }

  // Mobile navigation screens
  List<Widget> _getMobileScreens() {
    if (!_hasAdminAccess) {
      return [DirectoryScreen(key: _directoryKey)];
    }
    return [
      const UpdatesScreen(),
      const SizedBox(), // Placeholder for Post button (middle tab)
      DirectoryScreen(key: _directoryKey),
    ];
  }

  // Web navigation screens
  Widget _getWebScreen() {
    if (!_hasAdminAccess) {
      return DirectoryScreen(key: _directoryKey);
    }
    switch (_selectedIndex) {
      case 0:
        return DirectoryScreen(key: _directoryKey);
      case 1:
        return const UpdatesScreen();
      case 2:
        return const AdminScreen();
      default:
        return DirectoryScreen(key: _directoryKey);
    }
  }

  List<BottomNavigationBarItem> _getMobileNavItems() {
    return const [
      BottomNavigationBarItem(
        icon: Icon(Icons.campaign_rounded),
        label: 'Updates',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.add_circle, size: 32),
        label: 'Post',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.people),
        label: 'Directory',
      ),
    ];
  }

  List<NavigationRailDestination> _getWebNavDestinations() {
    final destinations = <NavigationRailDestination>[
      const NavigationRailDestination(
        icon: Icon(Icons.people_outline),
        selectedIcon: Icon(Icons.people),
        label: Text('Directory'),
      ),
    ];

    if (_hasAdminAccess) {
      destinations.add(const NavigationRailDestination(
        icon: Icon(Icons.campaign_outlined),
        selectedIcon: Icon(Icons.campaign_rounded),
        label: Text('Updates'),
      ));
      destinations.add(const NavigationRailDestination(
        icon: Icon(Icons.admin_panel_settings_outlined),
        selectedIcon: Icon(Icons.admin_panel_settings),
        label: Text('Admin'),
      ));
    }

    return destinations;
  }

  String _getAppBarTitle(bool isWeb) {
    if (!_hasAdminAccess) {
      return 'Directory';
    }
    if (isWeb) {
      switch (_selectedIndex) {
        case 0: return 'Directory';
        case 1: return 'Updates';
        case 2: return 'Admin Panel';
        default: return 'Prarobdho 95';
      }
    } else {
      switch (_selectedIndex) {
        case 0: return 'Updates';
        case 1: return 'Post';
        case 2: return 'Directory';
        default: return 'Prarobdho 95';
      }
    }
  }

  void _onMobileItemTapped(int index) {
    // If middle tab (Post) is tapped, open CreatePostScreen
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const CreatePostScreen(),
        ),
      ).then((success) {
        // If post was created, switch to Updates tab
        if (success == true) {
          setState(() {
            _selectedIndex = 0; // Updates tab
          });
        }
      });
      return;
    }
    
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onWebItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _showCreatePostModal() {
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
        setState(() {
          _selectedIndex = 1; // Updates tab on web
        });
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
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed('/login');
              }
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
                  onTap: () {
                    setState(() {
                      _selectedIndex = 0; // Go to Directory (home)
                    });
                  },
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
                // Create Post button for Updates tab
                if (_selectedIndex == 1)
                  TextButton.icon(
                    onPressed: _showCreatePostModal,
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text('Create Post', style: TextStyle(color: Colors.white)),
                  ),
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
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NotificationsScreen(),
                      ),
                    );
                  },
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
                if (_hasAdminAccess) ...[
                  NavigationRail(
                    selectedIndex: _selectedIndex,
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
                ],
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
                              _getPageIcon(),
                              color: AppTheme.primaryColor,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _getAppBarTitle(true),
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
                        child: _getWebScreen(),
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

  IconData _getPageIcon() {
    if (!_hasAdminAccess) {
      return Icons.people;
    }
    switch (_selectedIndex) {
      case 0: return Icons.people;
      case 1: return Icons.campaign_rounded;
      case 2: return Icons.admin_panel_settings;
      default: return Icons.home;
    }
  }

  Widget _buildMobileLayout(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final screens = _getMobileScreens();
    final navItems = _getMobileNavItems();

    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle(false)),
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
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationsScreen(),
                ),
              );
            },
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
      body: screens[_selectedIndex],
      bottomNavigationBar: _hasAdminAccess
          ? NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _onMobileItemTapped,
              destinations: navItems.map((item) {
                return NavigationDestination(
                  icon: item.icon,
                  label: item.label!,
                );
              }).toList(),
            )
          : null,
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
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            });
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
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => InsightsScreen(
                      onGroupSelected: (group) {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 2);
                        _directoryKey.currentState?.applyGroupFilter(group);
                      },
                      onProfessionSelected: (profession) {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 2);
                        _directoryKey.currentState?.applyProfessionFilter(profession);
                      },
                      onDistrictSelected: (district) {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 2);
                        _directoryKey.currentState?.applyDistrictFilter(district);
                      },
                      onBloodGroupSelected: (bloodGroup) {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 2);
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

    return CallListener(child: child);
  }
}
