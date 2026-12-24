import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../models/app_settings.dart';
import '../models/family_info.dart';
import '../services/app_settings_service.dart';
import '../services/family_service.dart';
import '../services/firebase_service.dart';
import '../services/messaging_service.dart';
import '../services/feed_activity_service.dart';
import '../services/calling_service.dart';
import '../services/presence_service.dart';
import '../services/role_service.dart';
import '../constants/profile_constants.dart';
import '../theme/app_theme.dart';
import '../utils/app_links.dart';
import '../utils/app_paths.dart';
import '../utils/directory_columns.dart';
import '../utils/messaging_launch.dart';
import '../widgets/family_card.dart';
import '../widgets/presence_badge.dart';
import '../widgets/profile_section_card.dart';

class UserDetailScreen extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;
  final bool isEmbedded; // For web master-detail layout
  final bool initialEditing; // Start in edit mode
  final bool canEditOthers; // Admin/superAdmin may edit this profile
  final VoidCallback? onBack;

  const UserDetailScreen({
    super.key,
    required this.userId,
    required this.userData,
    this.isEmbedded = false,
    this.initialEditing = false,
    this.canEditOthers = false,
    this.onBack,
  });

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  bool _canEditOthers = false;
  
  // Controllers for editable fields
  late TextEditingController _nickNameController;
  late TextEditingController _dobController;
  late TextEditingController _phoneController;
  late TextEditingController _altPhoneController;
  late TextEditingController _addressController;
  late TextEditingController _currentDistrictController;
  late TextEditingController _residentialAreaController;
  late TextEditingController _studentIdController;
  late TextEditingController _hallRoomController;
  late TextEditingController _professionController;
  late TextEditingController _professionalDetailsController;
  late TextEditingController _companyController;
  late TextEditingController _workLocationController;
  late TextEditingController _linkedInController;
  
  String? _selectedBloodGroup;
  String? _selectedHomeDistrict;
  String? _selectedCurrentDistrict;
  String? _selectedCountry;
  String? _selectedDepartment;
  String? _selectedHall;
  String? _selectedPoloSize;
  late Map<String, dynamic> _loadedProfile;
  String? _currentPhotoUrl;
  FamilyInfo _family = const FamilyInfo();

  @override
  void initState() {
    super.initState();
    _loadedProfile = Map<String, dynamic>.from(widget.userData);
    _initializeControllers();
    _canEditOthers = widget.canEditOthers;
    _isEditing = widget.initialEditing && _canEdit;
    _resolveEditPermission();
    _loadFamily();
  }

  Future<void> _loadFamily() async {
    final family = await FamilyService.get(widget.userId);
    if (!mounted) return;
    setState(() => _family = family);
  }

  void _initializeControllers() {
    _nickNameController = TextEditingController(text: widget.userData['nickName'] ?? '');
    _dobController = TextEditingController(text: widget.userData['dateOfBirth'] ?? '');
    _phoneController = TextEditingController(text: widget.userData['phoneNumber'] ?? '');
    _altPhoneController = TextEditingController(text: widget.userData['alternatePhone'] ?? '');
    _addressController = TextEditingController(text: widget.userData['address'] ?? '');
    _currentDistrictController = TextEditingController();
    _residentialAreaController = TextEditingController(text: widget.userData['residentialArea'] ?? '');
    _studentIdController = TextEditingController(text: widget.userData['studentId'] ?? '');
    _hallRoomController = TextEditingController(text: widget.userData['hallRoom'] ?? '');
    _professionController = TextEditingController(text: widget.userData['profession'] ?? '');
    _professionalDetailsController = TextEditingController(text: widget.userData['professionalDetails'] ?? '');
    _companyController = TextEditingController(text: widget.userData['company'] ?? '');
    _workLocationController = TextEditingController(text: widget.userData['workLocation'] ?? '');
    _linkedInController = TextEditingController(text: widget.userData['linkedIn'] ?? '');
    
    // Normalize blood group data (convert old formats like "0+ve" to "O+")
    _selectedBloodGroup = _normalizeBloodGroup(widget.userData['bloodGroup']);
    _selectedHomeDistrict = widget.userData['homeDistrict'];
    _selectedDepartment = ProfileConstants.departmentFrom(widget.userData);
    _selectedHall = ProfileConstants.hallFrom(widget.userData);
    _selectedCountry = ProfileConstants.countryOrDefault(widget.userData['country']?.toString());
    final currentDistrict = (widget.userData['currentDistrict'] ?? '').toString();
    if (ProfileConstants.isBangladesh(_selectedCountry)) {
      _selectedCurrentDistrict = currentDistrict.isEmpty ? null : currentDistrict;
    } else {
      _currentDistrictController.text = currentDistrict;
    }
    _selectedPoloSize = widget.userData['poloSize'];
    _currentPhotoUrl = widget.userData['photoUrl'];
  }
  
  // Helper method to normalize blood group values from old CSV format
  String? _normalizeBloodGroup(String? bloodGroup) {
    if (bloodGroup == null || bloodGroup.isEmpty) return null;
    
    // Convert old CSV formats to standard format
    final normalized = bloodGroup
        .replaceAll('0', 'O')  // Convert zero to letter O
        .replaceAll('ve', '')  // Remove 've' suffix
        .replaceAll('+', '+')  // Ensure + is standard
        .replaceAll('-', '-')  // Ensure - is standard
        .trim()
        .toUpperCase();
    
    // Only return if it's a valid blood group from our list
    if (ProfileConstants.bloodGroups.contains(normalized)) {
      return normalized;
    }
    
    return null;  // Invalid blood group, will show as "Not specified"
  }
  
  void _onCountryChanged(String? value) {
    setState(() {
      final wasBangladesh = ProfileConstants.isBangladesh(_selectedCountry);
      final isBangladesh = ProfileConstants.isBangladesh(value);
      if (wasBangladesh && !isBangladesh) {
        _currentDistrictController.text = _selectedCurrentDistrict ?? '';
        _selectedCurrentDistrict = null;
      } else if (!wasBangladesh && isBangladesh) {
        final text = _currentDistrictController.text.trim();
        _selectedCurrentDistrict =
            ProfileConstants.districts.contains(text) ? text : null;
        _currentDistrictController.text = '';
      }
      _selectedCountry = ProfileConstants.countryOrDefault(value);
    });
  }

  // Helper method to extract group from student ID (3rd digit)
  String _getGroupFromStudentId(String? studentId) {
    if (studentId == null || studentId.length < 3) {
      return '';
    }
    return studentId.substring(2, 3);  // Get the 3rd character (index 2)
  }

  @override
  void dispose() {
    _nickNameController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _addressController.dispose();
    _currentDistrictController.dispose();
    _residentialAreaController.dispose();
    _studentIdController.dispose();
    _hallRoomController.dispose();
    _professionController.dispose();
    _professionalDetailsController.dispose();
    _companyController.dispose();
    _workLocationController.dispose();
    _linkedInController.dispose();
    super.dispose();
  }

  bool _isSuperAdmin() {
    final user = FirebaseService.currentUser;
    return user?.email?.toLowerCase() == 'nayeem.ahmad@gmail.com';
  }

  bool _isCurrentUser() {
    return widget.userId == FirebaseService.currentUser?.uid;
  }

  bool get _canEdit =>
      _canEditOthers || _isSuperAdmin() || _isCurrentUser();

  bool get _isAdminViewer => _canEditOthers || _isSuperAdmin();

  bool get _familyCanRead => FamilyAccess.canRead(
        isAdmin: _isAdminViewer,
        isOwner: _isCurrentUser(),
        exists: _family.exists,
        visibleToSelf: _family.visibleToSelf,
        visibleToFriends: _family.visibleToFriends,
      );

  bool get _familyCanEditDetails => FamilyAccess.canEditDetails(
        isAdmin: _isAdminViewer,
        isOwner: _isCurrentUser(),
        exists: _family.exists,
        visibleToSelf: _family.visibleToSelf,
      );

  bool get _familyShowVisibility =>
      FamilyAccess.canEditVisibility(isAdmin: _isAdminViewer);

  Future<void> _resolveEditPermission() async {
    if (_canEditOthers) return;
    final isAdmin = await RoleService.isAdmin();
    final isSuperAdmin = await RoleService.isSuperAdmin();
    if (!mounted) return;
    final canEditOthers = isAdmin || isSuperAdmin;
    if (canEditOthers == _canEditOthers) return;
    setState(() {
      _canEditOthers = canEditOthers;
      if (widget.initialEditing && _canEdit) {
        _isEditing = true;
      } else if (!_canEdit) {
        _isEditing = false;
      }
    });
  }

  String _callName() {
    final name = (widget.userData['displayName'] as String?)?.trim() ?? '';
    return name.isEmpty ? 'Member' : name;
  }

  Future<void> _startMessage() async {
    final self = FirebaseService.currentUser?.uid;
    if (self == null || self.isEmpty) return;
    final other = DirectoryColumns.callTargetId(widget.userId, widget.userData);
    if (other == self) return;
    final id = await MessagingService.ensureDm(
      selfUid: self,
      otherUid: other,
    );
    MessagingLaunch.open(id);
    if (!mounted) return;
    if (!widget.isEmbedded && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dobController.text = '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.year}';
      });
    }
  }

  Future<void> _pickAndCropImage() async {
    if (!_canEdit) return;
    try {
      setState(() {
        _isUploadingImage = true;
      });

      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        final croppedFile = await ImageCropper().cropImage(
          sourcePath: image.path,
          aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop Profile Picture',
              toolbarColor: Colors.blue.shade400,
              toolbarWidgetColor: Colors.white,
              lockAspectRatio: true,
            ),
            IOSUiSettings(
              title: 'Crop Profile Picture',
              aspectRatioLockEnabled: true,
            ),
            WebUiSettings(
              context: context,
              presentStyle: WebPresentStyle.dialog,
              size: const CropperSize(width: 520, height: 520),
            ),
          ],
        );

        if (croppedFile != null) {
          final imageData = await croppedFile.readAsBytes();
          final photoUrl = await FirebaseService.uploadProfilePicture(
            imageData: imageData,
            uid: widget.userId,
          );

          setState(() {
            _currentPhotoUrl = photoUrl;
            _isUploadingImage = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Profile picture updated successfully!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          setState(() {
            _isUploadingImage = false;
          });
        }
      } else {
        setState(() {
          _isUploadingImage = false;
        });
      }
    } catch (e) {
      setState(() {
        _isUploadingImage = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_canEdit) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final studentId = _studentIdController.text.trim();
      final updates = {
        'nickName': _nickNameController.text.trim(),
        'dateOfBirth': _dobController.text.trim(),
        'bloodGroup': _selectedBloodGroup ?? '',
        'homeDistrict': _selectedHomeDistrict ?? '',
        'phoneNumber': _phoneController.text.trim(),
        'alternatePhone': _altPhoneController.text.trim(),
        'address': _addressController.text.trim(),
        'currentDistrict': ProfileConstants.currentDistrictForSave(
              country: _selectedCountry,
              selectedDistrict: _selectedCurrentDistrict,
              freeTextDistrict: _currentDistrictController.text,
            ) ??
            '',
        'country': ProfileConstants.countryOrDefault(_selectedCountry),
        'residentialArea': _residentialAreaController.text.trim(),
        'studentId': studentId,
        'group': _getGroupFromStudentId(studentId),
        'department': _selectedDepartment ?? '',
        'hallName': _selectedHall ?? '',
        'hallRoom': _hallRoomController.text.trim(),
        'profession': _professionController.text.trim(),
        'professionalDetails': _professionalDetailsController.text.trim(),
        'company': _companyController.text.trim(),
        'workLocation': _workLocationController.text.trim(),
        'poloSize': _selectedPoloSize ?? '',
        'linkedIn': _linkedInController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_currentPhotoUrl != null) {
        updates['photoUrl'] = _currentPhotoUrl!;
      }

      await FirebaseService.updateUserProfile(uid: widget.userId, data: updates);

      if (_familyCanEditDetails && _family.shouldPersist) {
        await FamilyService.save(
          uid: widget.userId,
          family: _family.copyWith(uid: widget.userId),
          updatedBy: FirebaseService.currentUser?.uid,
        );
      }

      await FeedActivityService.recordProfileUpdate(
        uid: widget.userId,
        name: widget.userData['displayName'] ??
            widget.userData['name'] ??
            'A member',
        studentId: studentId,
        before: _loadedProfile,
        after: updates,
      );
      _loadedProfile = {..._loadedProfile, ...updates};

      setState(() {
        _isSaving = false;
        _isEditing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating profile: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = _canEdit;

    // For embedded mode (web master-detail), don't wrap in Scaffold
    if (widget.isEmbedded) {
      return _buildContent(context, canEdit);
    }

    return PopScope(
      canPop: widget.onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack?.call();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.userData['displayName']?.toString() ?? 'User Profile'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          leading: widget.onBack == null
              ? null
              : IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onBack,
                ),
          actions: [
            IconButton(
              key: const Key('member-share'),
              icon: const Icon(Icons.share),
              tooltip: 'Share',
              onPressed: () => AppLinks.copyOrShare(
                context,
                AppPaths.member(widget.userId),
              ),
            ),
            if (canEdit && !_isEditing)
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () {
                  setState(() {
                    _isEditing = true;
                  });
                },
                tooltip: 'Edit Profile',
              ),
            if (_isEditing)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isEditing = false;
                    _initializeControllers();
                  });
                },
                tooltip: 'Cancel',
              ),
          ],
        ),
        body: _buildContent(context, canEdit),
      ),
    );
  }

  Widget _buildContent(BuildContext context, bool canEdit) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.blue.shade50,
            Colors.white,
          ],
        ),
      ),
      child: Column(
        children: [
          // Edit bar for embedded mode
          if (widget.isEmbedded)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.userData['displayName']?.toString() ?? 'User Profile',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (canEdit && !_isEditing)
                    TextButton.icon(
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Edit'),
                      onPressed: () {
                        setState(() {
                          _isEditing = true;
                        });
                      },
                    ),
                  if (_isEditing)
                    TextButton.icon(
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Cancel'),
                      onPressed: () {
                        setState(() {
                          _isEditing = false;
                          _initializeControllers();
                        });
                      },
                    ),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Header
                    Center(
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              StreamBuilder<Set<String>>(
                                stream: PresenceService.watchOnlineIds(),
                                builder: (context, onlineSnap) {
                                  final online = (onlineSnap.data ?? {}).contains(
                                    DirectoryColumns.callTargetId(
                                      widget.userId,
                                      widget.userData,
                                    ),
                                  );
                                  final avatar = _isUploadingImage
                                      ? Container(
                                          width: 120,
                                          height: 120,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.blue.shade100,
                                          ),
                                          child: const Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        )
                                      : _currentPhotoUrl != null &&
                                              _currentPhotoUrl!.isNotEmpty
                                          ? CircleAvatar(
                                              radius: 60,
                                              backgroundImage: NetworkImage(
                                                _currentPhotoUrl!,
                                              ),
                                            )
                                          : CircleAvatar(
                                              radius: 60,
                                              backgroundColor:
                                                  Colors.blue.shade100,
                                              child: Text(
                                                widget.userData['displayName']
                                                            ?.isNotEmpty ==
                                                        true
                                                    ? widget.userData[
                                                            'displayName'][0]
                                                        .toUpperCase()
                                                    : '?',
                                                style: TextStyle(
                                                  fontSize: 48,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.blue.shade700,
                                                ),
                                              ),
                                            );
                                  return PresenceBadge(
                                    online: online,
                                    child: avatar,
                                  );
                                },
                              ),
                              if (_isEditing && canEdit)
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade400,
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      icon: const Icon(Icons.camera_alt, color: Colors.white),
                                      onPressed: _pickAndCropImage,
                                      tooltip: 'Change Photo',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      const SizedBox(height: 16),
                      Text(
                        widget.userData['displayName'] ?? 'No Name',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 3,
                      ),
                      if (widget.userData['email'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            widget.userData['email'],
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                          ),
                        ),
                      if (_isCurrentUser())
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Your Profile',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ),
                      if (!DirectoryColumns.isSelf(
                        widget.userId,
                        widget.userData,
                        FirebaseService.currentUser?.uid,
                      ))
                        StreamBuilder<AppSettings>(
                          stream: AppSettingsService.watch(),
                          builder: (context, settingsSnap) {
                            final settings =
                                settingsSnap.data ?? AppSettings.defaults;
                            final showCall = settings.callingEnabledForClient(
                              isWeb: kIsWeb,
                            );
                            final showMessage = settings.messagingEnabled;
                            if (!showCall && !showMessage) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 12,
                                runSpacing: 8,
                                children: [
                                  if (showMessage)
                                    FilledButton.tonalIcon(
                                      onPressed: _startMessage,
                                      icon: const Icon(
                                        Icons.chat_bubble_outline,
                                        size: 20,
                                      ),
                                      label: const Text('Message'),
                                    ),
                                  if (showCall) ...[
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        CallingService.startCall(
                                          context: context,
                                          targetUserId:
                                              DirectoryColumns.callTargetId(
                                            widget.userId,
                                            widget.userData,
                                          ),
                                          targetUserName: _callName(),
                                          targetPhotoUrl: widget.userData[
                                              'photoUrl'] as String?,
                                          isVideo: false,
                                        );
                                      },
                                      icon: const Icon(Icons.call, size: 20),
                                      label: const Text('Voice Call'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF15803D),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        CallingService.startCall(
                                          context: context,
                                          targetUserId:
                                              DirectoryColumns.callTargetId(
                                            widget.userId,
                                            widget.userData,
                                          ),
                                          targetUserName: _callName(),
                                          targetPhotoUrl: widget.userData[
                                              'photoUrl'] as String?,
                                          isVideo: true,
                                        );
                                      },
                                      icon:
                                          const Icon(Icons.videocam, size: 20),
                                      label: const Text('Video Call'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.primaryColor,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Personal Information Section
                ProfileSectionCard(
                  title: 'Personal Information',
                  icon: Icons.person,
                  children: [
                    _buildTextField('Nickname', _nickNameController, Icons.badge_outlined),
                    _buildDateField('Date of Birth', _dobController, Icons.cake),
                    _buildDropdownField('Blood Group', _selectedBloodGroup, ProfileConstants.bloodGroups, (value) {
                      setState(() => _selectedBloodGroup = value);
                    }, Icons.bloodtype),
                    _buildDropdownField('Home District', _selectedHomeDistrict, ProfileConstants.districts, (value) {
                      setState(() => _selectedHomeDistrict = value);
                    }, Icons.home),
                  ],
                ),

                if (_familyCanRead)
                  FamilyCard(
                    key: ValueKey('family-${_family.uid}-${_family.exists}'),
                    family: _family,
                    editing: _isEditing && _familyCanEditDetails,
                    showVisibility: _familyShowVisibility,
                    onChanged: (value) => setState(() => _family = value),
                  ),

                // Contact Information Section
                ProfileSectionCard(
                  title: 'Contact Information',
                  icon: Icons.contact_phone,
                  children: [
                    _buildTextField('Mobile Number', _phoneController, Icons.phone),
                    _buildTextField('Alternate Phone', _altPhoneController, Icons.phone_android),
                    _buildTextField('Current Address', _addressController, Icons.location_on, maxLines: 2),
                    _buildDropdownField('Country', _selectedCountry, ProfileConstants.countries, _onCountryChanged, Icons.public),
                    if (ProfileConstants.isBangladesh(_selectedCountry))
                      _buildDropdownField('Current District', _selectedCurrentDistrict, ProfileConstants.districts, (value) {
                        setState(() => _selectedCurrentDistrict = value);
                      }, Icons.map_outlined)
                    else
                      _buildTextField('Current District / City', _currentDistrictController, Icons.map_outlined),
                    _buildTextField('Residential Area', _residentialAreaController, Icons.location_city),
                  ],
                ),

                // Academic Information Section
                ProfileSectionCard(
                  title: 'Academic Information',
                  icon: Icons.school,
                  children: [
                    _buildTextField('Student ID', _studentIdController, Icons.badge),
                    _buildDropdownField('Department', _selectedDepartment, ProfileConstants.departments, (value) {
                      setState(() => _selectedDepartment = value);
                    }, Icons.school),
                  ],
                ),

                ProfileSectionCard(
                  title: 'Hall Information',
                  icon: Icons.apartment_outlined,
                  children: [
                    _buildDropdownField('Hall Name', _selectedHall, ProfileConstants.halls, (value) {
                      setState(() => _selectedHall = value);
                    }, Icons.apartment_outlined),
                    _buildTextField(
                      'Room',
                      _hallRoomController,
                      Icons.meeting_room_outlined,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      validator: ProfileConstants.hallRoomError,
                    ),
                  ],
                ),

                // Professional Information Section
                ProfileSectionCard(
                  title: 'Professional Information',
                  icon: Icons.work,
                  children: [
                    _buildTextField('Profession', _professionController, Icons.business_center),
                    _buildTextField('Professional Details', _professionalDetailsController, Icons.description, maxLines: 2),
                    _buildTextField('Company', _companyController, Icons.business),
                    _buildTextField('Work Location', _workLocationController, Icons.pin_drop),
                  ],
                ),

                // Additional Information Section
                ProfileSectionCard(
                  title: 'Additional',
                  icon: Icons.more_horiz,
                  children: [
                    _buildDropdownField('Polo Size', _selectedPoloSize, ProfileConstants.shirtSizes, (value) {
                      setState(() => _selectedPoloSize = value);
                    }, Icons.checkroom),
                    _buildTextField('LinkedIn Profile', _linkedInController, Icons.link),
                  ],
                ),

                // Save Button (only visible when editing own or admin-editable profile)
                if (_isEditing && canEdit) ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveChanges,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade400,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Save Changes',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    IconData icon, {
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    final canChange = _isEditing && _canEdit;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        readOnly: !canChange,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        style: const TextStyle(color: Colors.black87),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: canChange ? Colors.white : Colors.grey.shade100,
        ),
      ),
    );
  }

  Widget _buildDateField(String label, TextEditingController controller, IconData icon) {
    final canChange = _isEditing && _canEdit;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        readOnly: true,
        onTap: canChange ? _selectDate : null,
        style: const TextStyle(color: Colors.black87),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: canChange ? const Icon(Icons.calendar_today) : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: canChange ? Colors.white : Colors.grey.shade100,
        ),
      ),
    );
  }

  Widget _buildDropdownField(String label, String? value, List<String> items, Function(String?) onChanged, IconData icon) {
    // Only use the value if it exists in the items list, otherwise treat as null
    final validValue = (value != null && value.isNotEmpty && items.contains(value)) ? value : null;
    final canChange = _isEditing && _canEdit;
    final display = validValue ?? 'Not specified';

    if (!canChange) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          initialValue: display,
          readOnly: true,
          style: const TextStyle(color: Colors.black87),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            filled: true,
            fillColor: Colors.grey.shade100,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: validValue,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        items: [
          const DropdownMenuItem<String>(value: null, child: Text('Not specified')),
          ...items.map((item) => DropdownMenuItem<String>(
                value: item,
                child: Text(item, overflow: TextOverflow.ellipsis),
              )),
        ],
        onChanged: onChanged,
        isExpanded: true,
        menuMaxHeight: 360,
      ),
    );
  }
}
