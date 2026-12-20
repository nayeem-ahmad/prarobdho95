import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_settings.dart';
import '../services/app_settings_service.dart';
import '../services/calling_service.dart';
import '../services/firebase_service.dart';
import '../services/messaging_service.dart';
import '../services/presence_service.dart';
import '../services/role_service.dart';
import '../constants/profile_constants.dart';
import '../models/membership_access.dart';
import '../models/user_role.dart';
import '../app_navigator.dart';
import '../utils/app_paths.dart';
import '../utils/app_links.dart';
import '../utils/directory_columns.dart';
import '../utils/messaging_launch.dart';
import '../utils/responsive_utils.dart';
import 'user_detail_screen.dart';
import 'member_form_screen.dart';
import '../widgets/directory_web_table.dart';
import '../widgets/presence_badge.dart';
import '../widgets/role_assignment_dialog.dart';
import '../theme/app_theme.dart';

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({
    super.key,
    this.selectedUserId,
    this.selectedUserEdit = false,
    this.onSelectionChanged,
  });

  final String? selectedUserId;
  final bool selectedUserEdit;
  final void Function(String? id, {bool edit})? onSelectionChanged;

  @override
  State<DirectoryScreen> createState() => DirectoryScreenState();
}

class DirectoryScreenState extends State<DirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _tableHScroll = ScrollController();
  String _searchQuery = '';
  Set<String> _visibleColumns = DirectoryColumns.defaultVisibleIds;
  Map<String, double> _columnWidths = {};
  String _sortColumnId = 'id';
  bool _sortAscending = true;
  String? _selectedDepartment;
  String? _selectedHall;
  String? _selectedProfession;
  String? _selectedDistrict;
  String? _selectedCountry;
  String? _selectedBloodGroup;
  bool _showFilters = false;
  List<String> _departmentOptions = [];
  List<String> _hallOptions = [];
  List<String> _professionOptions = [];
  List<String> _districtOptions = [];
  List<String> _bloodGroupOptions = [];
  int _filteredCount = 0; // Track current filtered contact count
  bool _isSuperAdmin = false;
  bool _isAdmin = false;
  
  // For web master-detail layout
  String? _selectedUserId;
  Map<String, dynamic>? _selectedUserData;
  bool _selectedUserEditMode = false;
  String? _fetchingMemberId;
  bool _missingMemberReported = false;

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
    _loadTablePrefs();
  }

  @override
  void didUpdateWidget(DirectoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedUserId == widget.selectedUserId) return;
    _missingMemberReported = false;
    _fetchingMemberId = null;
    if (widget.selectedUserId == null && widget.onSelectionChanged != null) {
      _selectedUserId = null;
      _selectedUserData = null;
      _selectedUserEditMode = false;
    }
  }

  String? get _shownUserId => widget.onSelectionChanged != null
      ? widget.selectedUserId
      : _selectedUserId;

  bool get _shownEdit => widget.onSelectionChanged != null
      ? widget.selectedUserEdit
      : _selectedUserEditMode;

  void _syncPathSelection(List<QueryDocumentSnapshot> docs) {
    final id = _shownUserId;
    if (id == null) return;
    for (final doc in docs) {
      if (doc.id != id) continue;
      final data = doc.data() as Map<String, dynamic>;
      if (!MembershipAccess.isVisibleInDirectory(data)) {
        _loadMissingMember(id);
        return;
      }
      if (_selectedUserId == id &&
          _selectedUserData != null &&
          _selectedUserEditMode == _shownEdit) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _shownUserId != id) return;
        setState(() {
          _selectedUserId = id;
          _selectedUserData = data;
          _selectedUserEditMode = _shownEdit;
        });
      });
      return;
    }
    _loadMissingMember(id);
  }

  Future<void> _loadMissingMember(String id) async {
    if (_fetchingMemberId == id || _missingMemberReported) return;
    _fetchingMemberId = id;
    final doc = await FirebaseService.getUserProfile(id);
    if (!mounted || _shownUserId != id) return;
    final data = doc.exists ? doc.data() as Map<String, dynamic> : null;
    if (data != null && MembershipAccess.isVisibleInDirectory(data)) {
      setState(() {
        _selectedUserId = id;
        _selectedUserData = data;
        _selectedUserEditMode = _shownEdit;
      });
      return;
    }
    _missingMemberReported = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This member is no longer available.')),
    );
    AppNavigator.replace(AppPaths.directory);
  }

  Future<void> _loadTablePrefs() async {
    final ids = await DirectoryColumnPrefs.load();
    final widths = await DirectoryColumnPrefs.loadWidths();
    final sort = await DirectoryColumnPrefs.loadSort();
    if (!mounted) return;
    setState(() {
      _visibleColumns = ids;
      _columnWidths = widths;
      _sortColumnId = sort.columnId;
      _sortAscending = sort.ascending;
    });
  }

  Future<void> _toggleVisibleColumn(String id) async {
    final next = DirectoryColumns.toggle(_visibleColumns, id);
    setState(() {
      _visibleColumns = next;
    });
    await DirectoryColumnPrefs.save(next);
  }

  Future<void> _showAllColumns() async {
    final next = DirectoryColumns.defaultVisibleIds;
    setState(() {
      _visibleColumns = next;
    });
    await DirectoryColumnPrefs.save(next);
  }

  Future<void> _onSort(String columnId) async {
    final next = DirectoryColumns.nextSort(
      _sortColumnId,
      _sortAscending,
      columnId,
    );
    if (!mounted) return;
    setState(() {
      _sortColumnId = next.columnId;
      _sortAscending = next.ascending;
    });
    await DirectoryColumnPrefs.saveSort(next.columnId, next.ascending);
  }

  Future<void> _onColumnResize(String id, double width) async {
    if (!mounted) return;
    final next = {..._columnWidths, id: width};
    setState(() {
      _columnWidths = next;
    });
    await DirectoryColumnPrefs.saveWidths(next);
  }

  Future<void> _checkAdminAccess() async {
    final isSuperAdmin = await RoleService.isSuperAdmin();
    final isAdmin = await RoleService.isAdmin();
    if (mounted) {
      setState(() {
        _isSuperAdmin = isSuperAdmin;
        _isAdmin = isAdmin;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tableHScroll.dispose();
    super.dispose();
  }

  void applyDepartmentFilter(String? department) {
    setState(() {
      _selectedDepartment = department;
      _showFilters = true;
      _searchQuery = '';
      _searchController.text = '';
    });
  }

  void applyHallFilter(String? hall) {
    setState(() {
      _selectedHall = hall;
      _showFilters = true;
      _searchQuery = '';
      _searchController.text = '';
    });
  }

  void applyProfessionFilter(String? profession) {
    setState(() {
      _selectedProfession = profession;
      _showFilters = true;
      _searchQuery = '';
      _searchController.text = '';
    });
  }

  void applyDistrictFilter(String? district) {
    setState(() {
      _selectedDistrict = district;
      _showFilters = true;
      _searchQuery = '';
      _searchController.text = '';
    });
  }

  void applyCountryFilter(String? country) {
    setState(() {
      _selectedCountry = country;
      _showFilters = true;
      _searchQuery = '';
      _searchController.text = '';
    });
  }

  void applyBloodGroupFilter(String? bloodGroup) {
    setState(() {
      _selectedBloodGroup = bloodGroup;
      _showFilters = true;
      _searchQuery = '';
      _searchController.text = '';
    });
  }

  // Toggle filter panel visibility
  void toggleFilters() {
    setState(() {
      _showFilters = !_showFilters;
    });
  }

  // Check if there are any active filters
  bool hasActiveFilters() {
    return _selectedDepartment != null ||
           _selectedHall != null ||
           _selectedProfession != null ||
           _selectedDistrict != null ||
           _selectedCountry != null ||
           _selectedBloodGroup != null;
  }

  void _resetFilters() {
    _selectedDepartment = null;
    _selectedHall = null;
    _selectedProfession = null;
    _selectedDistrict = null;
    _selectedCountry = null;
    _selectedBloodGroup = null;
  }

  // Get current filtered contact count
  int getFilteredCount() {
    return _filteredCount;
  }

  void _extractFilterOptions(List<QueryDocumentSnapshot> docs) {
    final departments = <String>{};
    final halls = <String>{};
    final professions = <String>{};
    final districts = <String>{};
    final bloodGroups = <String>{};
    
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final department = ProfileConstants.departmentFrom(data);
      final hall = ProfileConstants.hallFrom(data);
      final profession = data['profession']?.toString();
      final district = data['homeDistrict']?.toString();
      final bloodGroup = data['bloodGroup']?.toString();

      if (department != null && department.isNotEmpty) {
        departments.add(department);
      }
      if (hall != null && hall.isNotEmpty) {
        halls.add(hall);
      }
      if (profession != null && profession.isNotEmpty) {
        professions.add(profession);
      }
      if (district != null && district.isNotEmpty) {
        districts.add(district);
      }
      if (bloodGroup != null && bloodGroup.isNotEmpty) {
        bloodGroups.add(bloodGroup);
      }
    }

    _departmentOptions = departments.toList()..sort();
    _hallOptions = halls.toList()
      ..sort((a, b) {
        final aIndex = ProfileConstants.halls.indexOf(a);
        final bIndex = ProfileConstants.halls.indexOf(b);
        if (aIndex >= 0 && bIndex >= 0) return aIndex.compareTo(bIndex);
        if (aIndex >= 0) return -1;
        if (bIndex >= 0) return 1;
        return a.compareTo(b);
      });
    _professionOptions = professions.toList()..sort();
    _districtOptions = districts.toList()..sort();
    _bloodGroupOptions = bloodGroups.toList()..sort();
  }

  void _selectUser(String userId, Map<String, dynamic> userData, {bool editMode = false}) {
    if (widget.onSelectionChanged != null) {
      widget.onSelectionChanged!(userId, edit: editMode);
      return;
    }
    setState(() {
      _selectedUserId = userId;
      _selectedUserData = userData;
      _selectedUserEditMode = editMode;
    });
  }

  void _clearSelection() {
    if (widget.onSelectionChanged != null) {
      widget.onSelectionChanged!(null, edit: false);
      return;
    }
    setState(() {
      _selectedUserId = null;
      _selectedUserData = null;
      _selectedUserEditMode = false;
    });
  }

  void _startDirectoryCall(
    String userId,
    Map<String, dynamic> userData, {
    required bool isVideo,
  }) {
    final name = (userData['displayName'] as String?)?.trim() ?? '';
    CallingService.startCall(
      context: context,
      targetUserId: DirectoryColumns.callTargetId(userId, userData),
      targetUserName: name.isEmpty ? 'Member' : name,
      targetPhotoUrl: DirectoryColumns.photoUrl(userData),
      isVideo: isVideo,
    );
  }

  Future<void> _startDirectoryMessage(
    String userId,
    Map<String, dynamic> userData,
  ) async {
    final self = FirebaseService.currentUser?.uid;
    if (self == null || self.isEmpty) return;
    final other = DirectoryColumns.callTargetId(userId, userData);
    if (other == self) return;
    final id = await MessagingService.ensureDm(
      selfUid: self,
      otherUid: other,
    );
    MessagingLaunch.open(id);
  }

  @override
  Widget build(BuildContext context) {
    final isWebLayout = ResponsiveUtils.useWebLayout(context);
    
    if (isWebLayout) {
      return _buildWebLayout(context);
    }
    return _buildMobileLayout(context);
  }

  Widget _buildWebLayout(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final listWidth = screenWidth * 0.70; // 70% for list
    
    return Row(
      children: [
        // Left panel - Member list with search bar (70%)
        SizedBox(
          width: listWidth,
          child: Column(
            children: [
              // Search bar at top with filter icon
              _buildWebSearchBar(),
              // Inline filter options for web
              if (_showFilters) _buildWebFilterOptions(),
              // Filter chips showing active filters
              if (hasActiveFilters() && !_showFilters) _buildFilterChips(),
              // Member table
              Expanded(
                child: _buildMemberTable(),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        // Right panel - Member details or Insights (30%)
        Expanded(
          child: _shownUserId != null && _selectedUserData != null
              ? Column(
                  children: [
                    // Header with close button
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.person, size: 20, color: Colors.grey.shade600),
                          const SizedBox(width: 8),
                          const Text(
                            'Member Details',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          IconButton(
                            key: const Key('member-share'),
                            icon: const Icon(Icons.share, size: 20),
                            tooltip: 'Share',
                            onPressed: () => AppLinks.copyOrShare(
                              context,
                              AppPaths.member(_shownUserId!),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: _clearSelection,
                            tooltip: 'Close and show Insights',
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: UserDetailScreen(
                        key: ValueKey('${_shownUserId}_${_shownEdit}'),
                        userId: _shownUserId!,
                        userData: _selectedUserData!,
                        isEmbedded: true,
                        initialEditing: _shownEdit,
                        canEditOthers: _isAdmin || _isSuperAdmin,
                      ),
                    ),
                  ],
                )
              : _shownUserId != null
                  ? const Center(child: CircularProgressIndicator())
                  : _buildInsightsPanel(),
        ),
      ],
    );
  }

  Widget _buildWebFilterOptions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Filters',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (hasActiveFilters())
                TextButton(
                  onPressed: () {
                    setState(_resetFilters);
                  },
                  child: const Text('Clear all'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: _selectedDepartment,
                  decoration: InputDecoration(
                    labelText: 'Department',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._departmentOptions.map((d) => DropdownMenuItem(value: d, child: Text(d))),
                  ],
                  onChanged: (value) => setState(() => _selectedDepartment = value),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<String>(
                  value: _selectedHall,
                  decoration: InputDecoration(
                    labelText: 'Hall',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._hallOptions.map((h) => DropdownMenuItem(
                      value: h,
                      child: Text(h, overflow: TextOverflow.ellipsis),
                    )),
                  ],
                  onChanged: (value) => setState(() => _selectedHall = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<String>(
                  value: _selectedProfession,
                  decoration: InputDecoration(
                    labelText: 'Profession',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._professionOptions.map((p) => DropdownMenuItem(
                      value: p, 
                      child: Text(p, overflow: TextOverflow.ellipsis),
                    )),
                  ],
                  onChanged: (value) => setState(() => _selectedProfession = value),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  value: _selectedDistrict,
                  decoration: InputDecoration(
                    labelText: 'District',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._districtOptions.map((d) => DropdownMenuItem(
                      value: d, 
                      child: Text(d, overflow: TextOverflow.ellipsis),
                    )),
                  ],
                  onChanged: (value) => setState(() => _selectedDistrict = value),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: _selectedBloodGroup,
                  decoration: InputDecoration(
                    labelText: 'Blood Group',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ..._bloodGroupOptions.map((b) => DropdownMenuItem(value: b, child: Text(b))),
                  ],
                  onChanged: (value) => setState(() => _selectedBloodGroup = value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWebSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, ID, email, or phone...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          DirectoryColumnPickerButton(
            visibleColumnIds: _visibleColumns,
            onToggle: _toggleVisibleColumn,
            onShowAll: _showAllColumns,
          ),
          const SizedBox(width: 8),
          // Filter button beside search
          Container(
            decoration: BoxDecoration(
              color: hasActiveFilters() ? Colors.blue.shade50 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: hasActiveFilters() 
                  ? Border.all(color: Colors.blue.shade300) 
                  : null,
            ),
            child: IconButton(
              icon: Badge(
                isLabelVisible: hasActiveFilters(),
                child: Icon(
                  Icons.filter_list,
                  size: 22,
                  color: hasActiveFilters() ? Colors.blue.shade700 : Colors.grey.shade700,
                ),
              ),
              onPressed: toggleFilters,
              tooltip: 'Filters',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          if (_selectedDepartment != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(_selectedDepartment!),
                onDeleted: () => setState(() => _selectedDepartment = null),
                deleteIconColor: Colors.grey,
              ),
            ),
          if (_selectedHall != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(_selectedHall!),
                onDeleted: () => setState(() => _selectedHall = null),
                deleteIconColor: Colors.grey,
              ),
            ),
          if (_selectedProfession != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(_selectedProfession!),
                onDeleted: () => setState(() => _selectedProfession = null),
                deleteIconColor: Colors.grey,
              ),
            ),
          if (_selectedDistrict != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(_selectedDistrict!),
                onDeleted: () => setState(() => _selectedDistrict = null),
                deleteIconColor: Colors.grey,
              ),
            ),
          if (_selectedCountry != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(_selectedCountry!),
                onDeleted: () => setState(() => _selectedCountry = null),
                deleteIconColor: Colors.grey,
              ),
            ),
          if (_selectedBloodGroup != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(_selectedBloodGroup!),
                onDeleted: () => setState(() => _selectedBloodGroup = null),
                deleteIconColor: Colors.grey,
              ),
            ),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(_resetFilters);
            },
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseService.firestore.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error);
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.people_outline,
            title: 'No users found',
            subtitle: 'Be the first to register!',
          );
        }

        final docs = snapshot.data!.docs;
        _syncPathSelection(docs);
        final filteredUsers = _filterAndSortUsers(docs);

        // Update filtered count
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _filteredCount != filteredUsers.length) {
            setState(() {
              _filteredCount = filteredUsers.length;
            });
          }
        });

        // Note: No auto-select - show Insights panel by default until user clicks a member

        if (filteredUsers.isEmpty) {
          return _buildEmptyState(
            icon: Icons.search_off,
            title: 'No results found',
            subtitle: 'Try a different search term',
          );
        }

        return Column(
          children: [
            _buildCountBadge(filteredUsers.length),
            Expanded(
              child: StreamBuilder<AppSettings>(
                stream: AppSettingsService.watch(),
                builder: (context, settingsSnap) {
                  final settings = settingsSnap.data ?? AppSettings.defaults;
                  return StreamBuilder<Set<String>>(
                    stream: PresenceService.watchOnlineIds(),
                    builder: (context, onlineSnap) {
                      return DirectoryWebTable(
                    users: filteredUsers
                        .map(
                          (doc) => (
                            id: doc.id,
                            data: doc.data() as Map<String, dynamic>,
                          ),
                        )
                        .toList(),
                    visibleColumnIds: _visibleColumns,
                    selectedUserId: _shownUserId,
                    horizontalController: _tableHScroll,
                    currentUserId: FirebaseService.currentUser?.uid,
                    sortColumnId: _sortColumnId,
                    sortAscending: _sortAscending,
                    columnWidths: _columnWidths,
                    callingEnabled: settings.callingEnabledForClient(
                      isWeb: kIsWeb,
                    ),
                    onlineIds: onlineSnap.data ?? {},
                    messagingEnabled:
                        settings.messagingEnabled,
                    onSort: _onSort,
                    onColumnResize: _onColumnResize,
                    onView: _selectUser,
                    canEditOthers: _isAdmin || _isSuperAdmin,
                    onEdit: (userId, userData) =>
                        _selectUser(userId, userData, editMode: true),
                    onVoiceCall: (userId, userData) =>
                        _startDirectoryCall(userId, userData, isVideo: false),
                    onVideoCall: (userId, userData) =>
                        _startDirectoryCall(userId, userData, isVideo: true),
                    onMessage: _startDirectoryMessage,
                  );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInsightsPanel() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.primaryLight, AppTheme.primaryLighter],
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              border: Border(
                bottom: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.18)),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.insights, size: 20, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text(
                  'Insights',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const Spacer(),
                Text(
                  'Click to filter',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.primaryColor.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
          // Insights content
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseService.firestore.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError || !snapshot.hasData) {
                  return Center(
                    child: Text(
                      'Unable to load insights',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  );
                }

                final docs = snapshot.data!.docs.where((doc) {
                  return MembershipAccess.isVisibleInDirectory(
                    doc.data() as Map<String, dynamic>,
                  );
                }).toList();
                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      'No data available',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  );
                }

                // Build count maps
                final departmentCounts = _buildInsightsCountMapFrom(
                  docs,
                  (data) => ProfileConstants.departmentFrom(data),
                );
                final hallCounts = _buildInsightsCountMapFrom(
                  docs,
                  (data) => ProfileConstants.hallFrom(data),
                );
                final professionCounts = _buildInsightsCountMap(docs, 'profession');
                final districtCounts = _buildInsightsCountMap(docs, 'homeDistrict');
                final countryCounts = _buildInsightsCountMapFrom(
                  docs,
                  (data) => ProfileConstants.countryOrDefault(
                    data['country']?.toString(),
                  ),
                );
                final bloodGroupCounts = _buildInsightsCountMap(docs, 'bloodGroup');

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _CollapsibleInsightsSection(
                        title: 'Departments',
                        icon: Icons.school_outlined,
                        accentColor: AppTheme.insightDepartments,
                        items: _formatInsightsItems(departmentCounts),
                        activeValue: _selectedDepartment,
                        initiallyExpanded: true,
                        onItemTap: (value) {
                          setState(() {
                            if (_selectedDepartment == value) {
                              _selectedDepartment = null;
                            } else {
                              _selectedDepartment = value;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      _CollapsibleInsightsSection(
                        title: 'Halls',
                        icon: Icons.apartment_outlined,
                        accentColor: AppTheme.insightHalls,
                        items: _formatInsightsItems(hallCounts),
                        activeValue: _selectedHall,
                        initiallyExpanded: false,
                        onItemTap: (value) {
                          setState(() {
                            if (_selectedHall == value) {
                              _selectedHall = null;
                            } else {
                              _selectedHall = value;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      _CollapsibleInsightsSection(
                        title: 'Professions',
                        icon: Icons.work_outline,
                        accentColor: AppTheme.insightProfessions,
                        items: _formatInsightsItems(professionCounts),
                        activeValue: _selectedProfession,
                        initiallyExpanded: false,
                        onItemTap: (value) {
                          setState(() {
                            if (_selectedProfession == value) {
                              _selectedProfession = null;
                            } else {
                              _selectedProfession = value;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      _CollapsibleInsightsSection(
                        title: 'Districts',
                        icon: Icons.location_on_outlined,
                        accentColor: AppTheme.insightDistricts,
                        items: _formatInsightsItems(districtCounts),
                        activeValue: _selectedDistrict,
                        initiallyExpanded: false,
                        onItemTap: (value) {
                          setState(() {
                            if (_selectedDistrict == value) {
                              _selectedDistrict = null;
                            } else {
                              _selectedDistrict = value;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      _CollapsibleInsightsSection(
                        title: 'Current Country',
                        icon: Icons.public,
                        accentColor: AppTheme.insightCountries,
                        items: _formatInsightsItems(countryCounts),
                        activeValue: _selectedCountry,
                        initiallyExpanded: false,
                        onItemTap: (value) {
                          setState(() {
                            if (_selectedCountry == value) {
                              _selectedCountry = null;
                            } else {
                              _selectedCountry = value;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      _CollapsibleInsightsSection(
                        title: 'Blood Groups',
                        icon: Icons.bloodtype,
                        accentColor: AppTheme.insightBlood,
                        items: _formatInsightsItems(bloodGroupCounts),
                        activeValue: _selectedBloodGroup,
                        initiallyExpanded: false,
                        onItemTap: (value) {
                          setState(() {
                            if (_selectedBloodGroup == value) {
                              _selectedBloodGroup = null;
                            } else {
                              _selectedBloodGroup = value;
                            }
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Map<String, int> _buildInsightsCountMap(List<QueryDocumentSnapshot> docs, String field) {
    return _buildInsightsCountMapFrom(docs, (data) {
      final raw = data[field];
      if (raw is String) return raw;
      return raw?.toString();
    });
  }

  Map<String, int> _buildInsightsCountMapFrom(
    List<QueryDocumentSnapshot> docs,
    String? Function(Map<String, dynamic> data) valueOf,
  ) {
    final map = <String, int>{};
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      var value = (valueOf(data) ?? '').trim();
      if (value.isEmpty) {
        value = 'Not set';
      }
      map[value] = (map[value] ?? 0) + 1;
    }
    return map;
  }

  List<_InsightItem> _formatInsightsItems(Map<String, int> counts) {
    final sorted = counts.entries.toList()
      ..sort((a, b) {
        if (a.key == 'Not set') return 1;
        if (b.key == 'Not set') return -1;
        final valueCompare = b.value.compareTo(a.value);
        if (valueCompare != 0) return valueCompare;
        return a.key.compareTo(b.key);
      });

    return sorted.map((entry) {
      final key = entry.key;
      final normalized = key == 'Not set' ? null : key;
      return _InsightItem(
        value: normalized,
        display: normalized ?? 'Not set',
        count: entry.value,
      );
    }).toList();
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: StreamBuilder<Set<String>>(
                stream: PresenceService.watchOnlineIds(),
                builder: (context, onlineSnap) {
                  final onlineIds = onlineSnap.data ?? {};
                  return StreamBuilder<QuerySnapshot>(
            stream: FirebaseService.firestore.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return _buildErrorState(snapshot.error);
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                if (_shownUserId != null) {
                  _loadMissingMember(_shownUserId!);
                  if (_selectedUserData != null) {
                    return UserDetailScreen(
                      userId: _shownUserId!,
                      userData: _selectedUserData!,
                      initialEditing: _shownEdit,
                      canEditOthers: _isAdmin || _isSuperAdmin,
                      onBack: widget.onSelectionChanged == null
                          ? null
                          : _clearSelection,
                    );
                  }
                  return const Center(child: CircularProgressIndicator());
                }
                return _buildEmptyState(
                  icon: Icons.people_outline,
                  title: 'No users found',
                  subtitle: 'Be the first to register!',
                );
              }

              final docs = snapshot.data!.docs;
              _syncPathSelection(docs);
              final filteredUsers = _filterAndSortUsers(docs);

              if (_shownUserId != null) {
                if (_selectedUserData == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return UserDetailScreen(
                  userId: _shownUserId!,
                  userData: _selectedUserData!,
                  initialEditing: _shownEdit,
                  canEditOthers: _isAdmin || _isSuperAdmin,
                  onBack: widget.onSelectionChanged == null
                      ? null
                      : _clearSelection,
                );
              }

              // Update filtered count for AppBar badge
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _filteredCount != filteredUsers.length) {
                  setState(() {
                    _filteredCount = filteredUsers.length;
                  });
                }
              });

              if (filteredUsers.isEmpty) {
                return _buildEmptyState(
                  icon: Icons.search_off,
                  title: 'No results found',
                  subtitle: 'Try a different search term',
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCountBadge(filteredUsers.length),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: filteredUsers.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        thickness: 1,
                        color: Colors.grey.shade200,
                      ),
                      itemBuilder: (context, index) {
                        final doc = filteredUsers[index];
                        final userData = doc.data() as Map<String, dynamic>;
                        return _buildUserRow(
                          userId: doc.id,
                          displayName: userData['displayName'] ?? 'No Name',
                          email: userData['email'] ?? 'No Email',
                          phoneNumber: userData['phoneNumber'] ?? 'No Phone',
                          photoUrl: userData['photoUrl'],
                          nickName: userData['nickName'],
                          studentId: userData['studentId'],
                          userData: userData,
                          online: onlineIds.contains(
                            DirectoryColumns.callTargetId(doc.id, userData),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
                },
              ),
            ),
        ],
        ),
        // Semi-transparent backdrop when filters are shown
        if (_showFilters)
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _showFilters = false;
                });
              },
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
              ),
            ),
          ),
        // Sliding filter panel from right
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          top: 0,
          bottom: 0,
          right: _showFilters ? 0 : -MediaQuery.of(context).size.width * 0.85,
          width: MediaQuery.of(context).size.width * 0.85,
          child: _buildFilterPanel(),
        ),
      ],
    );
  }

  Widget _buildFilterPanel() {
    return Material(
      elevation: 8,
      child: Container(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header with close button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.filter_list, color: Colors.white, size: 24),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Search & Filters',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        setState(() {
                          _showFilters = false;
                        });
                      },
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ),
              // Filter content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSearchField(),
                      const SizedBox(height: 20),
                      const Text(
                        'Filters',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildDepartmentDropdown(),
                      const SizedBox(height: 12),
                      _buildHallDropdown(),
                      const SizedBox(height: 12),
                      _buildProfessionDropdown(),
                      const SizedBox(height: 12),
                      _buildDistrictDropdown(),
                      const SizedBox(height: 12),
                      _buildBloodGroupDropdown(),
                      if (hasActiveFilters()) ...[
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(_resetFilters);
                          },
                          icon: const Icon(Icons.clear_all),
                          label: const Text('Clear All Filters'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade400,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Search name, email, or phone',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                  });
                },
              )
            : null,
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      ),
      onChanged: (value) {
        setState(() {
          _searchQuery = value.toLowerCase();
        });
      },
    );
  }

  Widget _buildDepartmentDropdown() {
    return DropdownButtonFormField<String?>(
      value: _selectedDepartment,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Department',
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.grey.shade100,
      ),
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All departments'),
        ),
        ..._departmentOptions.map(
          (department) => DropdownMenuItem<String?>(
            value: department,
            child: Text(department),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _selectedDepartment = value;
        });
      },
    );
  }

  Widget _buildHallDropdown() {
    return DropdownButtonFormField<String?>(
      value: _selectedHall,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Hall',
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.grey.shade100,
      ),
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All halls'),
        ),
        ..._hallOptions.map(
          (hall) => DropdownMenuItem<String?>(
            value: hall,
            child: Text(
              hall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _selectedHall = value;
        });
      },
    );
  }

  Widget _buildProfessionDropdown() {
    return DropdownButtonFormField<String?>(
      value: _selectedProfession,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Profession',
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.grey.shade100,
      ),
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All professions'),
        ),
        ..._professionOptions.map(
          (profession) => DropdownMenuItem<String?>(
            value: profession,
            child: Text(
              profession,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _selectedProfession = value;
        });
      },
    );
  }

  Widget _buildDistrictDropdown() {
    return DropdownButtonFormField<String?>(
      value: _selectedDistrict,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Home District',
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.grey.shade100,
      ),
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All districts'),
        ),
        ..._districtOptions.map(
          (district) => DropdownMenuItem<String?>(
            value: district,
            child: Text(
              district,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _selectedDistrict = value;
        });
      },
    );
  }

  Widget _buildBloodGroupDropdown() {
    return DropdownButtonFormField<String?>(
      value: _selectedBloodGroup,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Blood Group',
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.grey.shade100,
      ),
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All blood groups'),
        ),
        ..._bloodGroupOptions.map(
          (bloodGroup) => DropdownMenuItem<String?>(
            value: bloodGroup,
            child: Text(
              bloodGroup,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _selectedBloodGroup = value;
        });
      },
    );
  }

  List<QueryDocumentSnapshot<Object?>> _filterAndSortUsers(
    List<QueryDocumentSnapshot<Object?>> docs,
  ) {
    final visible = docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return MembershipAccess.isVisibleInDirectory(data);
    }).toList();

    // Extract filter options from approved members only
    _extractFilterOptions(visible);
    
    final filtered = visible.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      if (_selectedDepartment != null) {
        final userDepartment = ProfileConstants.departmentFrom(data) ?? '';
        if (userDepartment != _selectedDepartment) {
          return false;
        }
      }

      if (_selectedHall != null) {
        final userHall = ProfileConstants.hallFrom(data) ?? '';
        if (userHall != _selectedHall) {
          return false;
        }
      }

      // Profession filter
      if (_selectedProfession != null) {
        final userProfession = data['profession']?.toString().trim() ?? '';
        if (userProfession.isEmpty || userProfession != _selectedProfession) {
          return false;
        }
      }

      // District filter
      if (_selectedDistrict != null) {
        final userDistrict = data['homeDistrict']?.toString().trim() ?? '';
        if (userDistrict.isEmpty || userDistrict != _selectedDistrict) {
          return false;
        }
      }

      if (_selectedCountry != null) {
        final userCountry = ProfileConstants.countryOrDefault(
          data['country']?.toString(),
        );
        if (userCountry != _selectedCountry) {
          return false;
        }
      }

      // Blood Group filter
      if (_selectedBloodGroup != null) {
        final userBloodGroup = data['bloodGroup']?.toString().trim() ?? '';
        if (userBloodGroup.isEmpty || userBloodGroup != _selectedBloodGroup) {
          return false;
        }
      }

      // Search query filter - check name, email, phone, and studentId
      if (_searchQuery.isEmpty) {
        return true;
      }

      final name = (data['displayName'] ?? '').toString().toLowerCase();
      final email = (data['email'] ?? '').toString().toLowerCase();
      final phone = (data['phoneNumber'] ?? '').toString().toLowerCase();
      final studentId = (data['studentId'] ?? '').toString().toLowerCase();

      return name.contains(_searchQuery) ||
          email.contains(_searchQuery) ||
          phone.contains(_searchQuery) ||
          studentId.contains(_searchQuery);
    }).toList();

    filtered.sort((a, b) {
      final dataA = a.data() as Map<String, dynamic>;
      final dataB = b.data() as Map<String, dynamic>;
      return DirectoryColumns.compareRows(
        dataA,
        dataB,
        _sortColumnId,
        _sortAscending,
      );
    });

    return filtered;
  }

  Widget _buildCountBadge(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_alt_outlined,
            size: 18,
            color: Colors.blue.shade600,
          ),
          const SizedBox(width: 6),
          Text(
            '$count ${count == 1 ? 'contact' : 'contacts'}',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.blue.shade700,
            ),
          ),
          if (hasActiveFilters() || _searchQuery.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(
              'found',
              style: TextStyle(
                color: Colors.blue.shade500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUserRow({
    required String userId,
    required String displayName,
    required String email,
    required String phoneNumber,
    String? photoUrl,
    String? nickName,
    String? studentId,
    Map<String, dynamic>? userData,
    bool online = false,
  }) {
    final currentUserId = FirebaseService.currentUser?.uid;
    final isCurrentUser = userId == currentUserId;

    return InkWell(
      onTap: () async {
        if (widget.onSelectionChanged != null) {
          widget.onSelectionChanged!(userId, edit: false);
          return;
        }
        final userDoc = await FirebaseService.getUserProfile(userId);
        if (userDoc.exists && mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => UserDetailScreen(
                userId: userId,
                userData: userDoc.data() as Map<String, dynamic>,
              ),
            ),
          );
        }
      },
      child: Padding(
  padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PresenceBadge(
                  online: online,
                  child: photoUrl != null && photoUrl.isNotEmpty
                      ? CircleAvatar(
                          radius: 28,
                          backgroundImage: NetworkImage(photoUrl),
                          backgroundColor: Colors.blue.shade100,
                        )
                      : CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.blue.shade100,
                          child: Text(
                            displayName.isNotEmpty
                                ? displayName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ),
                ),
                if (nickName != null && nickName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      nickName,
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ),
                      if (isCurrentUser)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Text(
                            'You',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue.shade600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 14,
                    runSpacing: 2,
                    children: [
                      if (email.isNotEmpty && email != 'No Email')
                        _buildInfoChip(Icons.email_outlined, email),
                      if (phoneNumber.isNotEmpty)
                        _buildInfoChip(Icons.phone_outlined, phoneNumber),
                      if (studentId != null && studentId.isNotEmpty)
                        _buildInfoChip(Icons.badge_outlined, studentId),
                    ],
                  ),
                ],
              ),
            ),
            // Admin menu: only admin/superAdmin may edit other members.
            if ((_isAdmin || _isSuperAdmin) && !isCurrentUser)
              _buildAdminMenu(userId, displayName, userData ?? {}),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminMenu(String userId, String userName, Map<String, dynamic> userData) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
      padding: EdgeInsets.zero,
      tooltip: 'Admin options',
      onSelected: (value) async {
        switch (value) {
          case 'edit':
            await _editMember(userId, userData);
            break;
          case 'role':
            await _assignRole(userId, userName, userData);
            break;
          case 'delete':
            await _deleteMember(userId, userName);
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit, size: 20, color: Colors.blue),
              SizedBox(width: 12),
              Text('Edit'),
            ],
          ),
        ),
        if (_isSuperAdmin || _isAdmin)
          const PopupMenuItem(
            value: 'role',
            child: Row(
              children: [
                Icon(Icons.admin_panel_settings, size: 20, color: Colors.orange),
                SizedBox(width: 12),
                Text('Change Role'),
              ],
            ),
          ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete, size: 20, color: Colors.red),
              SizedBox(width: 12),
              Text('Delete', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editMember(String userId, Map<String, dynamic> userData) async {
    final canEdit = await RoleService.canEditMember(userId);
    if (!canEdit) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You do not have permission to edit this member'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => MemberFormScreen(
          userId: userId,
          userData: userData,
        ),
      ),
    );

    if (result == true && mounted) {
      setState(() {}); // Refresh
    }
  }

  Future<void> _assignRole(String userId, String userName, Map<String, dynamic> userData) async {
    final currentRoleString = userData['role'] as String?;
    final currentRole = UserRoleExtension.fromString(currentRoleString);
    final userGroup = userData['group'] as String?;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => RoleAssignmentDialog(
        userId: userId,
        userName: userName,
        currentRole: currentRole,
        userGroup: userGroup,
      ),
    );

    if (result == true && mounted) {
      setState(() {}); // Refresh
    }
  }

  Future<void> _deleteMember(String userId, String userName) async {
    final canDelete = await RoleService.canEditMember(userId);
    if (!canDelete) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You do not have permission to delete this member'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Member'),
        content: Text('Are you sure you want to delete $userName? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseService.firestore.collection('users').doc(userId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$userName has been deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting member: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: Colors.grey.shade700,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.grey.shade800,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading users',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Make sure Firestore API is enabled in Firebase Console',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey.shade600,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// Helper class for insight items
class _InsightItem {
  final String? value;
  final String display;
  final int count;

  const _InsightItem({
    required this.value,
    required this.display,
    required this.count,
  });
}

// Collapsible section for insights panel
class _CollapsibleInsightsSection extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final List<_InsightItem> items;
  final String? activeValue;
  final bool initiallyExpanded;
  final void Function(String? value) onItemTap;

  const _CollapsibleInsightsSection({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.items,
    required this.activeValue,
    required this.initiallyExpanded,
    required this.onItemTap,
  });

  @override
  State<_CollapsibleInsightsSection> createState() => _CollapsibleInsightsSectionState();
}

class _CollapsibleInsightsSectionState extends State<_CollapsibleInsightsSection> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveFilter = widget.activeValue != null && 
        widget.items.any((item) => item.value == widget.activeValue);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasActiveFilter ? widget.accentColor.withValues(alpha: 0.5) : Colors.grey.shade200,
          width: hasActiveFilter ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header - clickable to expand/collapse
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(12),
              bottom: _isExpanded ? Radius.zero : const Radius.circular(12),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(11),
                  bottom: _isExpanded ? Radius.zero : const Radius.circular(11),
                ),
              ),
              child: Row(
                children: [
                  Icon(widget.icon, size: 20, color: widget.accentColor),
                  const SizedBox(width: 8),
                  Text(
                    widget.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: widget.accentColor,
                    ),
                  ),
                  if (hasActiveFilter) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: widget.accentColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        widget.activeValue!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    '${widget.items.length}',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
          // Expandable content
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: widget.items.map((item) {
                  final isActive = item.value == widget.activeValue;
                  return _InsightStatCard(
                    item: item,
                    accentColor: widget.accentColor,
                    isActive: isActive,
                    onTap: () => widget.onItemTap(item.value),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

// Individual stat card for insights
class _InsightStatCard extends StatelessWidget {
  final _InsightItem item;
  final Color accentColor;
  final bool isActive;
  final VoidCallback onTap;

  const _InsightStatCard({
    required this.item,
    required this.accentColor,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.value != null ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isActive 
                ? accentColor.withValues(alpha: 0.15) 
                : accentColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive 
                  ? accentColor 
                  : accentColor.withValues(alpha: 0.2),
              width: isActive ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isActive) ...[
                Icon(
                  Icons.check_circle,
                  size: 14,
                  color: accentColor,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  item.display,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive ? accentColor : Colors.grey.shade700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive 
                      ? accentColor 
                      : accentColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${item.count}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.white : accentColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
