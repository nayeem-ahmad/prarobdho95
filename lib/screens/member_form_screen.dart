import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/family_info.dart';
import '../services/family_service.dart';
import '../services/firebase_service.dart';
import '../services/feed_activity_service.dart';
import '../services/role_service.dart';
import '../constants/profile_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/family_card.dart';

class MemberFormScreen extends StatefulWidget {
  final String? userId; // null for new member, non-null for editing
  final Map<String, dynamic>? userData; // null for new member
  final FamilyInfo? initialFamily;
  final bool? isAdmin;

  const MemberFormScreen({
    super.key,
    this.userId,
    this.userData,
    this.initialFamily,
    this.isAdmin,
  });

  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  // Controllers for all fields
  late TextEditingController _displayNameController;
  late TextEditingController _emailController;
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
  
  bool get _isEditMode => widget.userId != null;
  String _originalEmail = ''; // To track if email changed
  String _originalStudentId = ''; // To track if student ID changed
  FamilyInfo _family = const FamilyInfo();
  bool _isAdmin = false;

  // Normalize blood group values from old format (O+ve) to new format (O+)
  String? _normalizeBloodGroup(String? value) {
    if (value == null) return null;
    
    // Map old formats to new formats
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

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.isAdmin ?? false;
    _initializeControllers();
    if (widget.isAdmin == null) {
      _resolveAdmin();
    }
  }

  Future<void> _resolveAdmin() async {
    final isAdmin =
        await RoleService.isAdmin() || await RoleService.isSuperAdmin();
    if (!mounted || isAdmin == _isAdmin) return;
    setState(() => _isAdmin = isAdmin);
  }

  void _initializeControllers() {
    _displayNameController = TextEditingController(text: widget.userData?['displayName'] ?? '');
    _emailController = TextEditingController(text: widget.userData?['email'] ?? '');
    _nickNameController = TextEditingController(text: widget.userData?['nickName'] ?? '');
    _dobController = TextEditingController(text: widget.userData?['dateOfBirth'] ?? '');
    _phoneController = TextEditingController(text: widget.userData?['phoneNumber'] ?? '');
    _altPhoneController = TextEditingController(text: widget.userData?['alternatePhone'] ?? '');
    _addressController = TextEditingController(text: widget.userData?['address'] ?? '');
    _currentDistrictController = TextEditingController();
    _residentialAreaController = TextEditingController(text: widget.userData?['residentialArea'] ?? '');
    _studentIdController = TextEditingController(text: widget.userData?['studentId'] ?? '');
    _hallRoomController = TextEditingController(text: widget.userData?['hallRoom'] ?? '');
    _professionController = TextEditingController(text: widget.userData?['profession'] ?? '');
    _professionalDetailsController = TextEditingController(text: widget.userData?['professionalDetails'] ?? '');
    _companyController = TextEditingController(text: widget.userData?['company'] ?? '');
    _workLocationController = TextEditingController(text: widget.userData?['workLocation'] ?? '');
    _linkedInController = TextEditingController(text: widget.userData?['linkedIn'] ?? '');

    // Normalize blood group from old format (O+ve) to new format (O+)
    _selectedBloodGroup = _normalizeBloodGroup(widget.userData?['bloodGroup']);
    _selectedHomeDistrict = widget.userData?['homeDistrict'];
    _selectedDepartment = ProfileConstants.departmentFrom(widget.userData);
    _selectedHall = ProfileConstants.hallFrom(widget.userData);
    _selectedCountry = ProfileConstants.countryOrDefault(widget.userData?['country']?.toString());
    final currentDistrict = (widget.userData?['currentDistrict'] ?? '').toString();
    if (ProfileConstants.isBangladesh(_selectedCountry)) {
      _selectedCurrentDistrict = currentDistrict.isEmpty ? null : currentDistrict;
    } else {
      _currentDistrictController.text = currentDistrict;
    }
    _selectedPoloSize = widget.userData?['poloSize'];
    
    _originalEmail = widget.userData?['email'] ?? '';
    _originalStudentId = widget.userData?['studentId'] ?? '';
    _family = widget.initialFamily ??
        FamilyInfo(uid: widget.userId ?? '');
    if (widget.initialFamily == null && widget.userId != null) {
      _loadFamily();
    }
  }

  Future<void> _loadFamily() async {
    final uid = widget.userId;
    if (uid == null) return;
    final family = await FamilyService.get(uid);
    if (!mounted) return;
    setState(() => _family = family);
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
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
    return studentId.substring(2, 3);
  }

  // Check if email is unique in the database
  Future<bool> _isEmailUnique(String email) async {
    try {
      // Empty email is allowed (optional field)
      if (email.isEmpty) {
        return true;
      }

      // If editing and email hasn't changed, it's valid
      if (_isEditMode && email.toLowerCase() == _originalEmail.toLowerCase()) {
        return true;
      }

      final QuerySnapshot result = await FirebaseService.firestore
          .collection('users')
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();

      return result.docs.isEmpty;
    } catch (e) {
      print('Error checking email uniqueness: $e');
      return false;
    }
  }

  // Check if Student ID is unique in the database
  Future<bool> _isStudentIdUnique(String studentId) async {
    try {
      // Empty student ID is allowed
      if (studentId.isEmpty) {
        return true;
      }

      // If editing and student ID hasn't changed, it's valid
      if (_isEditMode && studentId == _originalStudentId) {
        return true;
      }

      final QuerySnapshot result = await FirebaseService.firestore
          .collection('users')
          .where('studentId', isEqualTo: studentId)
          .limit(1)
          .get();

      return result.docs.isEmpty;
    } catch (e) {
      print('Error checking Student ID uniqueness: $e');
      return false;
    }
  }

  Future<void> _saveMember() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Check email uniqueness
    final email = _emailController.text.trim();
    final isEmailUnique = await _isEmailUnique(email);
    
    if (!isEmailUnique) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This email is already registered in the system.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Check Student ID uniqueness
    final studentId = _studentIdController.text.trim();
    final isStudentIdUnique = await _isStudentIdUnique(studentId);
    
    if (!isStudentIdUnique) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This Student ID is already registered in the system.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final memberData = {
        'displayName': _displayNameController.text.trim(),
        'email': email.toLowerCase(),
        'nickName': _nickNameController.text.trim(),
        'dateOfBirth': _dobController.text.trim(),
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
        'department': _selectedDepartment ?? '',
        'hallName': _selectedHall ?? '',
        'hallRoom': _hallRoomController.text.trim(),
        'profession': _professionController.text.trim(),
        'professionalDetails': _professionalDetailsController.text.trim(),
        'company': _companyController.text.trim(),
        'workLocation': _workLocationController.text.trim(),
        'linkedIn': _linkedInController.text.trim(),
        'bloodGroup': _selectedBloodGroup,
        'homeDistrict': _selectedHomeDistrict,
        'poloSize': _selectedPoloSize,
        'group': _getGroupFromStudentId(studentId),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_isEditMode) {
        // Update existing member
        await FirebaseService.firestore
            .collection('users')
            .doc(widget.userId)
            .update(memberData);

        if (_isAdmin && _family.shouldPersist) {
          await FamilyService.save(
            uid: widget.userId!,
            family: _family.copyWith(uid: widget.userId),
            updatedBy: FirebaseService.currentUser?.uid,
          );
        }

        await FeedActivityService.recordProfileUpdate(
          uid: widget.userId!,
          name: _displayNameController.text.trim(),
          studentId: studentId,
          before: widget.userData,
          after: memberData,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Member updated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate success
        }
      } else {
        // Add new member - use studentId as document ID if provided
        final docId = studentId.isNotEmpty ? studentId : null;
        memberData['createdAt'] = FieldValue.serverTimestamp();
        memberData['photoUrl'] = ''; // Default empty photo
        
        String newMemberId;
        if (docId != null) {
          await FirebaseService.firestore
              .collection('users')
              .doc(docId)
              .set(memberData);
          newMemberId = docId;
        } else {
          final docRef = await FirebaseService.firestore
              .collection('users')
              .add(memberData);
          newMemberId = docRef.id;
        }
        
        if (_isAdmin && _family.shouldPersist) {
          await FamilyService.save(
            uid: newMemberId,
            family: _family.copyWith(uid: newMemberId),
            updatedBy: FirebaseService.currentUser?.uid,
          );
        }

        await FeedActivityService.recordJoined(
          uid: newMemberId,
          name: _displayNameController.text.trim(),
          department: FeedActivityService.departmentOf(memberData),
          studentId: studentId,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Member added successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate success
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.userId == null ? 'Add Member' : 'Edit Member'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Container(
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
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // Required Fields Section
              _buildSectionHeader('Required Information', Icons.person),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _displayNameController,
                label: 'Full Name *',
                icon: Icons.person,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Full name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _studentIdController,
                label: 'Student ID *',
                icon: Icons.badge,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Student ID is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _emailController,
                label: 'Email (Optional)',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  // Only validate format if email is provided
                  if (value != null && value.trim().isNotEmpty) {
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                      return 'Enter a valid email';
                    }
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 24),
              
              // Personal Information Section
              _buildSectionHeader('Personal Information', Icons.info),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _nickNameController,
                label: 'Nick Name',
                icon: Icons.tag,
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _dobController,
                label: 'Date of Birth',
                icon: Icons.cake,
                keyboardType: TextInputType.datetime,
              ),
              const SizedBox(height: 12),
              
              _buildDropdownField(
                value: _selectedBloodGroup,
                items: ProfileConstants.bloodGroups,
                label: 'Blood Group',
                icon: Icons.bloodtype,
                onChanged: (value) {
                  setState(() {
                    _selectedBloodGroup = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              
              _buildDropdownField(
                value: _selectedHomeDistrict,
                items: ProfileConstants.districts,
                label: 'Home District',
                icon: Icons.home,
                onChanged: (value) {
                  setState(() {
                    _selectedHomeDistrict = value;
                  });
                },
              ),
              
              const SizedBox(height: 24),

              if (_isAdmin) ...[
                FamilyCard(
                  key: ValueKey('family-${_family.uid}-${_family.exists}'),
                  family: _family,
                  editing: true,
                  showVisibility: true,
                  onChanged: (value) => setState(() => _family = value),
                ),
                const SizedBox(height: 24),
              ],
              
              // Contact Information Section
              _buildSectionHeader('Contact Information', Icons.contact_phone),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _phoneController,
                label: 'Phone Number (Optional)',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _altPhoneController,
                label: 'Alternate Phone (Optional)',
                icon: Icons.phone_android,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _addressController,
                label: 'Current Address',
                icon: Icons.location_on,
                maxLines: 2,
              ),
              const SizedBox(height: 12),

              _buildDropdownField(
                value: _selectedCountry,
                items: ProfileConstants.countries,
                label: 'Country',
                icon: Icons.public,
                onChanged: _onCountryChanged,
              ),
              const SizedBox(height: 12),

              if (ProfileConstants.isBangladesh(_selectedCountry))
                _buildDropdownField(
                  value: _selectedCurrentDistrict,
                  items: ProfileConstants.districts,
                  label: 'Current District',
                  icon: Icons.map_outlined,
                  onChanged: (value) {
                    setState(() {
                      _selectedCurrentDistrict = value;
                    });
                  },
                )
              else
                _buildTextField(
                  controller: _currentDistrictController,
                  label: 'Current District / City',
                  icon: Icons.map_outlined,
                ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _residentialAreaController,
                label: 'Residential Area',
                icon: Icons.location_city,
              ),
              
              const SizedBox(height: 24),
              
              // Education Section
              _buildSectionHeader('Education', Icons.school),
              const SizedBox(height: 12),
              
              _buildDropdownField(
                value: _selectedDepartment,
                items: ProfileConstants.departments,
                label: 'Department',
                icon: Icons.school,
                onChanged: (value) {
                  setState(() {
                    _selectedDepartment = value;
                  });
                },
              ),

              const SizedBox(height: 24),

              _buildSectionHeader('Hall Information', Icons.apartment_outlined),
              const SizedBox(height: 12),

              _buildDropdownField(
                value: _selectedHall,
                items: ProfileConstants.halls,
                label: 'Hall Name',
                icon: Icons.apartment_outlined,
                onChanged: (value) {
                  setState(() {
                    _selectedHall = value;
                  });
                },
              ),
              const SizedBox(height: 12),

              _buildTextField(
                controller: _hallRoomController,
                label: 'Room',
                icon: Icons.meeting_room_outlined,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                validator: ProfileConstants.hallRoomError,
              ),
              
              const SizedBox(height: 24),
              
              // Professional Information Section
              _buildSectionHeader('Professional Information', Icons.work),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _professionController,
                label: 'Profession',
                icon: Icons.work_outline,
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _professionalDetailsController,
                label: 'Professional Details',
                icon: Icons.description,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _companyController,
                label: 'Company',
                icon: Icons.business,
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _workLocationController,
                label: 'Work Location',
                icon: Icons.place,
              ),
              const SizedBox(height: 12),
              
              _buildTextField(
                controller: _linkedInController,
                label: 'LinkedIn Profile',
                icon: Icons.link,
                keyboardType: TextInputType.url,
              ),
              
              const SizedBox(height: 24),
              
              // Other Information Section
              _buildSectionHeader('Other Information', Icons.checkroom),
              const SizedBox(height: 12),
              
              _buildDropdownField(
                value: _selectedPoloSize,
                items: ProfileConstants.shirtSizes,
                label: 'Polo Size',
                icon: Icons.checkroom,
                onChanged: (value) {
                  setState(() {
                    _selectedPoloSize = value;
                  });
                },
              ),
              
              const SizedBox(height: 32),
              
              // Save Button
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveMember,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(_isEditMode ? Icons.save : Icons.add),
                  label: Text(
                    _isSaving 
                        ? 'Saving...' 
                        : (_isEditMode ? 'Update Member' : 'Add Member'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.blue.shade700, size: 24),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade900,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildDropdownField({
    required String? value,
    required List<String> items,
    required String label,
    required IconData icon,
    required void Function(String?) onChanged,
  }) {
    // Ensure value is in items list, otherwise set to null
    final validValue = (value != null && items.contains(value)) ? value : null;
    
    return DropdownButtonFormField<String>(
      value: validValue,
      items: items
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(item),
              ))
          .toList(),
      onChanged: onChanged,
      isExpanded: true,
      menuMaxHeight: 360,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
        // Show hint if value was invalid
        hintText: (value != null && !items.contains(value)) 
            ? 'Current: $value (not in list)' 
            : null,
      ),
    );
  }
}
