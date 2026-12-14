import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/membership_access.dart';

void main() {
  test('legacy profiles without approvalStatus are approved', () {
    expect(MembershipAccess.isApproved({'email': 'old@example.com'}), isTrue);
    expect(MembershipAccess.isApproved({}), isTrue);
  });

  test('missing profile is pending, not approved', () {
    expect(MembershipAccess.isApproved(null), isFalse);
    expect(
      ApprovalStatus.fromData(null),
      ApprovalStatus.pending,
    );
  });

  test('explicit pending and rejected are not approved', () {
    expect(
      MembershipAccess.isApproved({'approvalStatus': 'pending'}),
      isFalse,
    );
    expect(
      MembershipAccess.isApproved({'approvalStatus': 'rejected'}),
      isFalse,
    );
    expect(
      MembershipAccess.isApproved({'approvalStatus': 'approved'}),
      isTrue,
    );
  });

  test('superadmin email is always approved', () {
    expect(
      MembershipAccess.isApproved(
        {'approvalStatus': 'pending'},
        email: 'nayeem.ahmad@gmail.com',
      ),
      isTrue,
    );
  });

  test('directory members with a student ID skip the registration form', () {
    expect(
      MembershipAccess.existingMemberSkipsForm({
        'studentId': '95301023',
        'displayName': 'CSV Member',
        'email': 'csv@example.com',
      }),
      isTrue,
    );
    expect(
      MembershipAccess.existingMemberSkipsForm({
        'email': 'new@example.com',
        'displayName': 'Google Name',
        'approvalStatus': 'pending',
      }),
      isFalse,
    );
  });

  test('admins skip the registration form', () {
    expect(
      MembershipAccess.existingMemberSkipsForm({'role': 'admin'}),
      isTrue,
    );
    expect(
      MembershipAccess.existingMemberSkipsForm({'role': 'groupAdmin'}),
      isTrue,
    );
  });

  test('new users need the profile form until they submit', () {
    expect(
      MembershipAccess.needsProfileForm({
        'approvalStatus': 'pending',
        'email': 'new@example.com',
      }),
      isTrue,
    );
    expect(
      MembershipAccess.needsProfileForm({
        'approvalStatus': 'pending',
        'profileSubmitted': true,
        'studentId': '95301023',
      }),
      isFalse,
    );
  });

  test('rejected users can resubmit the form', () {
    expect(
      MembershipAccess.needsProfileForm({
        'approvalStatus': 'rejected',
        'profileSubmitted': true,
        'studentId': '95301023',
      }),
      isTrue,
    );
  });

  test('email-matched directory members skip the form and wait', () {
    final matched = {
      'approvalStatus': 'pending',
      'profileSubmitted': true,
      'studentId': '95301023',
      'displayName': 'CSV Member',
    };
    expect(MembershipAccess.needsProfileForm(matched), isFalse);
    expect(MembershipAccess.isApproved(matched), isFalse);
  });

  test('gate sends signed-out users to sign-in', () {
    expect(
      MembershipAccess.gate(signedIn: false, profileLoading: false),
      AccessGate.signIn,
    );
  });

  test('gate waits for the profile snapshot', () {
    expect(
      MembershipAccess.gate(signedIn: true, profileLoading: true),
      AccessGate.loading,
    );
    expect(
      MembershipAccess.gate(signedIn: true, profileLoading: false),
      AccessGate.loading,
    );
  });

  test('gate shows register, pending, or home from the profile', () {
    expect(
      MembershipAccess.gate(
        signedIn: true,
        profileLoading: false,
        profile: {'approvalStatus': 'pending'},
        email: 'new@example.com',
      ),
      AccessGate.register,
    );
    expect(
      MembershipAccess.gate(
        signedIn: true,
        profileLoading: false,
        profile: {
          'approvalStatus': 'pending',
          'profileSubmitted': true,
          'studentId': '95301023',
        },
        email: 'new@example.com',
      ),
      AccessGate.pending,
    );
    expect(
      MembershipAccess.gate(
        signedIn: true,
        profileLoading: false,
        profile: {'displayName': 'Legacy'},
        email: 'old@example.com',
      ),
      AccessGate.home,
    );
  });

  test('registration requires student ID, name, and a BUET department', () {
    expect(
      MembershipAccess.validateRegistration(
        studentId: '',
        displayName: 'Nayeem',
        department: 'CSE',
      ),
      'Enter your student ID',
    );
    expect(
      MembershipAccess.validateRegistration(
        studentId: '9530123',
        displayName: '  ',
        department: 'CSE',
      ),
      'Enter your name',
    );
    expect(
      MembershipAccess.validateRegistration(
        studentId: '9530123',
        displayName: 'Nayeem',
        department: null,
      ),
      'Select your department',
    );
    expect(
      MembershipAccess.validateRegistration(
        studentId: '9530123',
        displayName: 'Nayeem',
        department: 'Economics',
      ),
      'Select a valid department',
    );
    expect(
      MembershipAccess.validateRegistration(
        studentId: '9530123',
        displayName: 'Nayeem',
        department: 'CSE',
      ),
      isNull,
    );
  });

  test('student ID must be exactly 7 digits starting with 95', () {
    const message = 'Student ID must be 7 digits and start with 95';
    expect(
      MembershipAccess.validateStudentId('9430123'),
      message,
    );
    expect(
      MembershipAccess.validateStudentId('953012'),
      message,
    );
    expect(
      MembershipAccess.validateStudentId('95301234'),
      message,
    );
    expect(
      MembershipAccess.validateStudentId('95AB123'),
      message,
    );
    expect(MembershipAccess.validateStudentId('9530123'), isNull);
    expect(MembershipAccess.validateStudentId(' 9530123 '), isNull);
  });

  test('group is the third digit of student ID', () {
    expect(MembershipAccess.groupFromStudentId('95301023'), '3');
    expect(MembershipAccess.groupFromStudentId('95'), isNull);
  });

  test('pending profiles stay out of the directory', () {
    expect(
      MembershipAccess.isVisibleInDirectory({'approvalStatus': 'pending'}),
      isFalse,
    );
    expect(
      MembershipAccess.isVisibleInDirectory({'approvalStatus': 'rejected'}),
      isFalse,
    );
    expect(
      MembershipAccess.isVisibleInDirectory({'displayName': 'Legacy'}),
      isTrue,
    );
  });
}
