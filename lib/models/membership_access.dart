import '../constants/profile_constants.dart';

enum ApprovalStatus {
  pending,
  approved,
  rejected;

  String get value => name;

  static ApprovalStatus fromData(Map<String, dynamic>? data) {
    if (data == null) {
      return ApprovalStatus.pending;
    }
    final raw = data['approvalStatus'] as String?;
    if (raw == null || raw.isEmpty) {
      return ApprovalStatus.approved;
    }
    switch (raw) {
      case 'pending':
        return ApprovalStatus.pending;
      case 'rejected':
        return ApprovalStatus.rejected;
      default:
        return ApprovalStatus.approved;
    }
  }
}

enum AccessGate { signIn, loading, register, pending, home }

class MembershipAccess {
  static const superAdminEmail = 'nayeem.ahmad@gmail.com';

  static bool isSuperAdminEmail(String? email) =>
      email?.toLowerCase() == superAdminEmail;

  static bool isApproved(Map<String, dynamic>? data, {String? email}) {
    if (isSuperAdminEmail(email)) {
      return true;
    }
    return ApprovalStatus.fromData(data) == ApprovalStatus.approved;
  }

  static bool existingMemberSkipsForm(Map<String, dynamic>? existing) {
    if (existing == null) {
      return false;
    }
    if (isApproved(existing, email: existing['email'] as String?)) {
      return true;
    }
    final studentId = (existing['studentId'] as String?)?.trim() ?? '';
    if (studentId.isNotEmpty) {
      return true;
    }
    final role = existing['role'] as String?;
    return role == 'admin' ||
        role == 'superadmin' ||
        role == 'superAdmin' ||
        role == 'groupAdmin';
  }

  static bool needsProfileForm(Map<String, dynamic>? data, {String? email}) {
    if (isApproved(data, email: email)) {
      return false;
    }
    if (ApprovalStatus.fromData(data) == ApprovalStatus.rejected) {
      return true;
    }
    if (existingMemberSkipsForm(data)) {
      return false;
    }
    return data?['profileSubmitted'] != true;
  }

  static AccessGate gate({
    required bool signedIn,
    required bool profileLoading,
    Map<String, dynamic>? profile,
    String? email,
  }) {
    if (!signedIn) {
      return AccessGate.signIn;
    }
    if (profileLoading || profile == null) {
      return AccessGate.loading;
    }
    if (isApproved(profile, email: email)) {
      return AccessGate.home;
    }
    if (needsProfileForm(profile, email: email)) {
      return AccessGate.register;
    }
    return AccessGate.pending;
  }

  static final studentIdPattern = RegExp(r'^95\d{5}$');

  static String? validateStudentId(String studentId) {
    final id = studentId.trim();
    if (id.isEmpty) {
      return 'Enter your student ID';
    }
    if (!studentIdPattern.hasMatch(id)) {
      return 'Student ID must be 7 digits and start with 95';
    }
    return null;
  }

  static String? validateRegistration({
    required String studentId,
    required String displayName,
    required String? department,
  }) {
    final studentIdError = validateStudentId(studentId);
    if (studentIdError != null) {
      return studentIdError;
    }
    if (displayName.trim().isEmpty) {
      return 'Enter your name';
    }
    if (department == null || department.trim().isEmpty) {
      return 'Select your department';
    }
    if (!ProfileConstants.departments.contains(department)) {
      return 'Select a valid department';
    }
    return null;
  }

  static String? groupFromStudentId(String? studentId) {
    final id = studentId?.trim() ?? '';
    if (id.length < 3) {
      return null;
    }
    return id.substring(2, 3);
  }

  static bool isVisibleInDirectory(Map<String, dynamic>? data) {
    return isApproved(data);
  }
}
