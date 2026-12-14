import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/membership_access.dart';
import 'firebase_service.dart';

/// Phone authentication service for Firebase Phone Auth
class PhoneAuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseService.firestore;
  
  static String? _verificationId;
  static int? _resendToken;

  /// Check if phone number exists in the database
  static Future<bool> checkPhoneExists(String phoneNumber) async {
    try {
      final cleanPhone = _cleanPhoneNumber(phoneNumber);
      final formattedPhone = _formatPhoneNumber(phoneNumber);
      
      // Try with formatted phone first (+880...)
      var query = await _firestore
          .collection('users')
          .where('phoneNumber', isEqualTo: formattedPhone)
          .limit(1)
          .get();
      
      if (query.docs.isNotEmpty) {
        print('✅ Phone found with format: $formattedPhone');
        return true;
      }
      
      // Try with clean phone (no +)
      query = await _firestore
          .collection('users')
          .where('phoneNumber', isEqualTo: cleanPhone)
          .limit(1)
          .get();
      
      if (query.docs.isNotEmpty) {
        print('✅ Phone found with format: $cleanPhone');
        return true;
      }
      
      // Try without country code (local format)
      if (cleanPhone.startsWith('880')) {
        final localPhone = '0${cleanPhone.substring(3)}';
        query = await _firestore
            .collection('users')
            .where('phoneNumber', isEqualTo: localPhone)
            .limit(1)
            .get();
        
        if (query.docs.isNotEmpty) {
          print('✅ Phone found with format: $localPhone');
          return true;
        }
      }
      
      print('❌ Phone not found. Tried: $formattedPhone, $cleanPhone');
      return false;
    } catch (e) {
      print('Error checking phone: $e');
      return false;
    }
  }

  /// Send verification code to phone number
  static Future<void> sendVerificationCode({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
    required Function() onAutoVerifyCompleted,
  }) async {
    try {
      final cleanPhone = _formatPhoneNumber(phoneNumber);
      print('📱 Sending verification code to: $cleanPhone');

      await _auth.verifyPhoneNumber(
        phoneNumber: cleanPhone,
        timeout: const Duration(seconds: 60),
        
        // Called when verification is completed automatically (Android only)
        verificationCompleted: (PhoneAuthCredential credential) async {
          print('✅ Auto verification completed');
          onAutoVerifyCompleted();
        },
        
        // Called when verification fails
        verificationFailed: (FirebaseAuthException e) {
          print('❌ Verification failed: ${e.message}');
          if (e.code == 'invalid-phone-number') {
            onError('Invalid phone number format. Please include country code (e.g., +880...)');
          } else if (e.code == 'too-many-requests') {
            onError('Too many requests. Please try again later.');
          } else {
            onError(e.message ?? 'Verification failed. Please try again.');
          }
        },
        
        // Called when code is sent
        codeSent: (String verificationId, int? resendToken) {
          print('📨 Code sent successfully');
          _verificationId = verificationId;
          _resendToken = resendToken;
          onCodeSent(verificationId);
        },
        
        // Called when auto-retrieval times out
        codeAutoRetrievalTimeout: (String verificationId) {
          print('⏰ Auto retrieval timeout');
          _verificationId = verificationId;
        },
        
        forceResendingToken: _resendToken,
      );
    } catch (e) {
      print('Error sending verification code: $e');
      onError('Failed to send verification code. Please check your phone number.');
    }
  }

  /// Verify the OTP code
  static Future<UserCredential> verifyCode({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      
      final userCredential = await _auth.signInWithCredential(credential);
      
      // Update or create user profile in Firestore
      await _updateUserProfile(userCredential.user!);
      
      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-verification-code') {
        throw 'Invalid verification code. Please try again.';
      } else if (e.code == 'session-expired') {
        throw 'Verification code has expired. Please request a new code.';
      }
      throw e.message ?? 'Verification failed';
    }
  }

  /// Link phone number to existing account
  static Future<void> linkPhoneToAccount({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw 'No user signed in';
      }

      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      
      await user.linkWithCredential(credential);
      
      // Update user profile
      await _updateUserProfile(user);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'provider-already-linked') {
        throw 'Phone number is already linked to this account.';
      } else if (e.code == 'credential-already-in-use') {
        throw 'This phone number is already linked to another account.';
      }
      throw e.message ?? 'Failed to link phone number';
    }
  }

  /// Update user profile in Firestore
  static Future<void> _updateUserProfile(User user) async {
    try {
      final userDoc = _firestore.collection('users').doc(user.uid);
      final docSnapshot = await userDoc.get();
      
      final data = {
        'phoneNumber': user.phoneNumber ?? '',
        'authProvider': 'phone',
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      if (docSnapshot.exists) {
        // Update existing user
        await userDoc.update(data);
      } else {
        // Create new user profile
        final superAdmin = MembershipAccess.isSuperAdminEmail(user.email);
        await userDoc.set({
          ...data,
          'email': user.email ?? '',
          'displayName': user.displayName ?? '',
          'photoUrl': user.photoURL ?? '',
          'hasPassword': false,
          'role': superAdmin ? 'superadmin' : 'member',
          'approvalStatus': superAdmin
              ? ApprovalStatus.approved.value
              : ApprovalStatus.pending.value,
          'profileSubmitted': superAdmin,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error updating user profile: $e');
    }
  }

  /// Format phone number with country code
  static String _formatPhoneNumber(String phoneNumber) {
    String cleaned = _cleanPhoneNumber(phoneNumber);
    
    // If doesn't start with +, assume Bangladesh (+880)
    if (!cleaned.startsWith('+')) {
      // Remove leading 0 if present
      if (cleaned.startsWith('0')) {
        cleaned = cleaned.substring(1);
      }
      cleaned = '+880$cleaned';
    }
    
    return cleaned;
  }

  /// Clean phone number (remove spaces, dashes, etc.)
  static String _cleanPhoneNumber(String phoneNumber) {
    return phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
  }

  /// Validate phone number format
  static String? validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your phone number';
    }
    
    final cleaned = _cleanPhoneNumber(value);
    
    // Check if it's a valid length (10-15 digits)
    if (cleaned.replaceAll('+', '').length < 10 || 
        cleaned.replaceAll('+', '').length > 15) {
      return 'Please enter a valid phone number';
    }
    
    return null;
  }

  /// Resend verification code
  static Future<void> resendCode({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
    required Function() onAutoVerifyCompleted,
  }) async {
    await sendVerificationCode(
      phoneNumber: phoneNumber,
      onCodeSent: onCodeSent,
      onError: onError,
      onAutoVerifyCompleted: onAutoVerifyCompleted,
    );
  }

  /// Sign out
  static Future<void> signOut() async {
    await _auth.signOut();
    _verificationId = null;
    _resendToken = null;
  }
}
