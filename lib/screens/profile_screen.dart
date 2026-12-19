import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../constants/profile_constants.dart';
import '../models/family_info.dart';
import '../services/family_service.dart';
import '../services/feed_activity_service.dart';
import '../services/firebase_service.dart';
import '../services/role_service.dart';
import '../widgets/family_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Personal Information
  final _nickNameController = TextEditingController();
  final _dobController = TextEditingController();
  String? _selectedBloodGroup;
  String? _selectedHomeDistrict;
  String? _selectedCurrentDistrict;
  String? _selectedCountry = ProfileConstants.defaultCountry;
  String? _selectedDepartment;
  String? _selectedHall;
  
  // Contact Information
  final _phoneController = TextEditingController();
  final _altPhoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _currentDistrictController = TextEditingController();
  final _residentialAreaController = TextEditingController();
  
  // Academic Information
  final _studentIdController = TextEditingController();
  final _hallRoomController = TextEditingController();
  
  // Professional Information
  final _professionController = TextEditingController();
  final _professionalDetailsController = TextEditingController();
  final _companyController = TextEditingController();
  final _workLocationController = TextEditingController();
  
  // Additional
  String? _selectedPoloSize;
  final _linkedInController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  String? _currentPhotoUrl;
  Map<String, dynamic>? _loadedProfile;
  FamilyInfo _family = const FamilyInfo();
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    // Personal Information
    _nickNameController.dispose();
    _dobController.dispose();
    
    // Contact Information
    _phoneController.dispose();
    _altPhoneController.dispose();
    _addressController.dispose();
    _currentDistrictController.dispose();
    _residentialAreaController.dispose();
    
    // Academic Information
    _studentIdController.dispose();
    _hallRoomController.dispose();
    
    // Professional Information
    _professionController.dispose();
    _professionalDetailsController.dispose();
    _companyController.dispose();
    _workLocationController.dispose();
    
    // Additional
    _linkedInController.dispose();
    
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    try {
      final user = FirebaseService.currentUser;
      if (user != null) {
        setState(() {
          _currentPhotoUrl = user.photoURL;
        });
        
        final doc = await FirebaseService.getUserProfile(user.uid);
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          setState(() {
            // Personal Information
            _nickNameController.text = data['nickName'] ?? '';
            _dobController.text = data['dateOfBirth'] ?? '';
            _selectedBloodGroup = _normalizeBloodGroup(data['bloodGroup']);
            _selectedHomeDistrict = data['homeDistrict'];
            _selectedDepartment = ProfileConstants.departmentFrom(data);
            _selectedHall = ProfileConstants.hallFrom(data);
            _selectedCountry = ProfileConstants.countryOrDefault(data['country']?.toString());
            final currentDistrict = (data['currentDistrict'] ?? '').toString();
            if (ProfileConstants.isBangladesh(_selectedCountry)) {
              _selectedCurrentDistrict = currentDistrict.isEmpty ? null : currentDistrict;
              _currentDistrictController.text = '';
            } else {
              _selectedCurrentDistrict = null;
              _currentDistrictController.text = currentDistrict;
            }
            
            // Contact Information
            _phoneController.text = data['phoneNumber'] ?? '';
            _altPhoneController.text = data['altPhoneNumber'] ?? '';
            _addressController.text = data['address'] ?? '';
            _residentialAreaController.text = data['residentialArea'] ?? '';
            
            // Academic Information
            _studentIdController.text = data['studentId'] ?? '';
            _hallRoomController.text = data['hallRoom'] ?? '';
            
            // Professional Information
            _professionController.text = data['profession'] ?? '';
            _professionalDetailsController.text = data['professionalDetails'] ?? '';
            _companyController.text = data['company'] ?? '';
            _workLocationController.text = data['workLocation'] ?? '';
            
            // Additional
            _selectedPoloSize = data['poloSize'];
            _linkedInController.text = data['linkedIn'] ?? '';
            
            // Use custom photo if available, otherwise Google photo
            _currentPhotoUrl = data['photoUrl'] ?? user.photoURL;
            _loadedProfile = Map<String, dynamic>.from(data);
            _isLoading = false;
          });
          await _loadFamily(user.uid);
        } else {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading profile: $e')),
        );
      }
    }
  }

  Future<void> _loadFamily(String uid) async {
    final isAdmin =
        await RoleService.isAdmin() || await RoleService.isSuperAdmin();
    final family = await FamilyService.get(uid);
    if (!mounted) return;
    setState(() {
      _isAdmin = isAdmin;
      _family = family;
    });
  }

  bool get _familyCanRead => FamilyAccess.canRead(
        isAdmin: _isAdmin,
        isOwner: true,
        exists: _family.exists,
        visibleToSelf: _family.visibleToSelf,
        visibleToFriends: _family.visibleToFriends,
      );

  bool get _familyCanEditDetails => FamilyAccess.canEditDetails(
        isAdmin: _isAdmin,
        isOwner: true,
        exists: _family.exists,
        visibleToSelf: _family.visibleToSelf,
      );

  // Normalize blood group values from old format (O+ve) to new format (O+)
  String? _normalizeBloodGroup(String? value) {
    if (value == null || value.isEmpty) return null;
    
    final Map<String, String> bloodGroupMap = {
      'A+ve': 'A+',
      'A-ve': 'A-',
      'B+ve': 'B+',
      'B-ve': 'B-',
      'O+ve': 'O+',
      'O-ve': 'O-',
      'AB+ve': 'AB+',
      'AB-ve': 'AB-',
    };
    
    return bloodGroupMap[value] ?? value;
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

  Future<void> _pickAndCropImage(ImageSource source) async {
    try {
      final colorScheme = Theme.of(context).colorScheme;
      
      // Pick image
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (pickedFile == null) return;

      // Crop image with square aspect ratio
      final CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Picture',
            toolbarColor: colorScheme.primary,
            toolbarWidgetColor: colorScheme.onPrimary,
            lockAspectRatio: true,
            initAspectRatio: CropAspectRatioPreset.square,
          ),
          IOSUiSettings(
            title: 'Crop Profile Picture',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
          WebUiSettings(
            context: context,
            presentStyle: WebPresentStyle.dialog,
            size: const CropperSize(width: 520, height: 520),
          ),
        ],
      );

      if (croppedFile == null) return;

      setState(() => _isUploadingImage = true);

      final user = FirebaseService.currentUser;
      if (user != null) {
        final downloadUrl = await FirebaseService.uploadProfilePicture(
          uid: user.uid,
          imageData: await croppedFile.readAsBytes(),
        );

        if (downloadUrl != null && mounted) {
          setState(() {
            _currentPhotoUrl = downloadUrl;
            _isUploadingImage = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile picture updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        } else if (mounted) {
          setState(() => _isUploadingImage = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to upload profile picture'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isUploadingImage = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  'Change Profile Picture',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Icon(Icons.camera_alt, color: colorScheme.primary),
                  title: const Text('Take Photo'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndCropImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.photo_library, color: colorScheme.primary),
                  title: const Text('Choose from Gallery'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndCropImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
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
        _dobController.text = '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final user = FirebaseService.currentUser;
      if (user != null) {
        final after = {
          // Personal Information
          'nickName': _nickNameController.text.trim(),
          'dateOfBirth': _dobController.text.trim(),
          'bloodGroup': _selectedBloodGroup,
          'homeDistrict': _selectedHomeDistrict,
          
          // Contact Information
          'phoneNumber': _phoneController.text.trim(),
          'altPhoneNumber': _altPhoneController.text.trim(),
          'address': _addressController.text.trim(),
          'currentDistrict': ProfileConstants.currentDistrictForSave(
                country: _selectedCountry,
                selectedDistrict: _selectedCurrentDistrict,
                freeTextDistrict: _currentDistrictController.text,
              ) ??
              '',
          'country': ProfileConstants.countryOrDefault(_selectedCountry),
          'residentialArea': _residentialAreaController.text.trim(),
          
          // Academic Information
          'studentId': _studentIdController.text.trim(),
          'department': _selectedDepartment ?? '',
          'hallName': _selectedHall ?? '',
          'hallRoom': _hallRoomController.text.trim(),
          
          // Professional Information
          'profession': _professionController.text.trim(),
          'professionalDetails': _professionalDetailsController.text.trim(),
          'company': _companyController.text.trim(),
          'workLocation': _workLocationController.text.trim(),
          
          // Additional
          'poloSize': _selectedPoloSize,
          'linkedIn': _linkedInController.text.trim(),
        };
        await FirebaseService.updateUserProfile(
          uid: user.uid,
          data: after,
        );

        if (_familyCanEditDetails && _family.shouldPersist) {
          await FamilyService.save(
            uid: user.uid,
            family: _family.copyWith(uid: user.uid),
            updatedBy: user.uid,
          );
        }

        await FeedActivityService.recordProfileUpdate(
          uid: user.uid,
          name: user.displayName ??
              (_loadedProfile?['displayName'] as String?) ??
              'A member',
          studentId: _studentIdController.text.trim(),
          before: _loadedProfile,
          after: after,
        );
        _loadedProfile = {...?_loadedProfile, ...after};

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseService.currentUser;
    final colorScheme = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colorScheme.surfaceContainerLow,
              colorScheme.surface,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // Header with Profile Pic and Name/Email
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Picture with Change Button
                  Stack(
                    children: [
                      _isUploadingImage
                          ? Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colorScheme.primaryContainer,
                              ),
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            )
                          : _currentPhotoUrl != null && _currentPhotoUrl!.isNotEmpty
                              ? CircleAvatar(
                                  radius: 40,
                                  backgroundImage: NetworkImage(_currentPhotoUrl!),
                                  backgroundColor: colorScheme.primaryContainer,
                                )
                              : CircleAvatar(
                                  radius: 40,
                                  backgroundColor: colorScheme.primaryContainer,
                                  child: Icon(
                                    Icons.person,
                                    size: 40,
                                    color: colorScheme.primary,
                                  ),
                                ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _showImageSourceDialog,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: colorScheme.surface, width: 2),
                            ),
                            child: Icon(
                              Icons.camera_alt,
                              size: 20,
                              color: colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  
                  // Name and Email
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'User',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? 'No email',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Personal Information Section
              _buildSectionCard(
                title: 'Personal Information',
                children: [
                  _buildTextField(
                    controller: _nickNameController,
                    label: 'Nick Name',
                    icon: Icons.person_outline,
                    hint: 'Enter your nick name',
                  ),
                  const SizedBox(height: 16),
                  _buildDateField(
                    controller: _dobController,
                    label: 'Date of Birth',
                    icon: Icons.cake,
                    hint: 'Select your date of birth',
                    onTap: _selectDate,
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Blood Group',
                    icon: Icons.bloodtype,
                    value: _selectedBloodGroup,
                    items: ProfileConstants.bloodGroups,
                    hint: 'Select blood group',
                    onChanged: (value) => setState(() => _selectedBloodGroup = value),
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Home District',
                    icon: Icons.home,
                    value: _selectedHomeDistrict,
                    items: ProfileConstants.districts,
                    hint: 'Select home district',
                    onChanged: (value) => setState(() => _selectedHomeDistrict = value),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_familyCanRead)
                FamilyCard(
                  key: ValueKey('family-${_family.uid}-${_family.exists}'),
                  family: _family,
                  editing: _familyCanEditDetails,
                  showVisibility: FamilyAccess.canEditVisibility(isAdmin: _isAdmin),
                  onChanged: (value) => setState(() => _family = value),
                ),
              if (_familyCanRead) const SizedBox(height: 16),

              // Contact Information Section
              _buildSectionCard(
                title: 'Contact Information',
                children: [
                  _buildTextField(
                    controller: _phoneController,
                    label: 'Mobile Number',
                    icon: Icons.phone,
                    keyboardType: TextInputType.phone,
                    hint: 'Enter your mobile number',
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _altPhoneController,
                    label: 'Alternative Mobile (Optional)',
                    icon: Icons.phone_android,
                    keyboardType: TextInputType.phone,
                    hint: 'Enter alternative number',
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _addressController,
                    label: 'Current Address',
                    icon: Icons.location_on,
                    hint: 'Enter your current address',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Country',
                    icon: Icons.public,
                    value: _selectedCountry,
                    items: ProfileConstants.countries,
                    hint: 'Select country',
                    onChanged: _onCountryChanged,
                  ),
                  const SizedBox(height: 16),
                  if (ProfileConstants.isBangladesh(_selectedCountry))
                    _buildDropdownField(
                      label: 'Current District',
                      icon: Icons.map_outlined,
                      value: _selectedCurrentDistrict,
                      items: ProfileConstants.districts,
                      hint: 'Select current district',
                      onChanged: (value) =>
                          setState(() => _selectedCurrentDistrict = value),
                    )
                  else
                    _buildTextField(
                      controller: _currentDistrictController,
                      label: 'Current District / City',
                      icon: Icons.map_outlined,
                      hint: 'Enter your current city or district',
                    ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _residentialAreaController,
                    label: 'Residential Area (Optional)',
                    icon: Icons.location_city,
                    hint: 'e.g., Dhanmondi, Dhaka',
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Academic Information Section
              _buildSectionCard(
                title: 'Academic Information',
                children: [
                  _buildTextField(
                    controller: _studentIdController,
                    label: 'Student ID',
                    icon: Icons.badge,
                    hint: 'Enter your student ID',
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Department',
                    icon: Icons.school,
                    value: _selectedDepartment,
                    items: ProfileConstants.departments,
                    hint: 'Select department',
                    onChanged: (value) =>
                        setState(() => _selectedDepartment = value),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _buildSectionCard(
                title: 'Hall Information',
                children: [
                  _buildDropdownField(
                    label: 'Hall Name',
                    icon: Icons.apartment_outlined,
                    value: _selectedHall,
                    items: ProfileConstants.halls,
                    hint: 'Select hall',
                    onChanged: (value) => setState(() => _selectedHall = value),
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _hallRoomController,
                    label: 'Room',
                    icon: Icons.meeting_room_outlined,
                    hint: '3 or 4 digits',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    validator: ProfileConstants.hallRoomError,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Professional Information Section
              _buildSectionCard(
                title: 'Professional Information',
                children: [
                  _buildTextField(
                    controller: _professionController,
                    label: 'Profession (Optional)',
                    icon: Icons.work,
                    hint: 'e.g., Doctor, Engineer, Banker',
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _professionalDetailsController,
                    label: 'Professional Details (Optional)',
                    icon: Icons.description,
                    hint: 'Designation, responsibilities, etc.',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _companyController,
                    label: 'Company/Organization (Optional)',
                    icon: Icons.business,
                    hint: 'Enter company name',
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _workLocationController,
                    label: 'Work Location (Optional)',
                    icon: Icons.location_city,
                    hint: 'e.g., Dhaka, Bangladesh',
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Additional Information Section
              _buildSectionCard(
                title: 'Additional Information',
                children: [
                  _buildDropdownField(
                    label: 'Polo/T-Shirt Size (Optional)',
                    icon: Icons.checkroom,
                    value: _selectedPoloSize,
                    items: ProfileConstants.shirtSizes,
                    hint: 'Select your size',
                    onChanged: (value) => setState(() => _selectedPoloSize = value),
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _linkedInController,
                    label: 'LinkedIn Profile (Optional)',
                    icon: Icons.link,
                    hint: 'Enter LinkedIn URL',
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isSaving
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.onPrimary,
                            ),
                          ),
                        )
                      : const Text('Save Profile'),
                ),
              ),
              const SizedBox(height: 16),
              
              // Logout Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    // Show confirmation dialog
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) {
                        final dialogColorScheme = Theme.of(context).colorScheme;
                        return AlertDialog(
                          title: const Text('Sign Out'),
                          content: const Text('Are you sure you want to sign out?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: Text(
                                'Sign Out',
                                style: TextStyle(color: dialogColorScheme.error),
                              ),
                            ),
                          ],
                        );
                      },
                    );

                    if (confirmed == true && mounted) {
                      await FirebaseService.signOut();
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error, width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    required VoidCallback onTap,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        suffixIcon: const Icon(Icons.calendar_today),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required String hint,
    required Function(String?) onChanged,
  }) {
    // Ensure value is in items list, otherwise set to null
    final safeValue = (value != null && value.isNotEmpty && items.contains(value)) ? value : null;
    
    return DropdownButtonFormField<String>(
      value: safeValue,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      items: items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
      onChanged: onChanged,
      isExpanded: true,
      menuMaxHeight: 360,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      keyboardType: keyboardType,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      validator: validator,
    );
  }
}