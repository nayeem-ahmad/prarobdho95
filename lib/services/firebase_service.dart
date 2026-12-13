import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:typed_data';
import 'cloudinary_service.dart';
import 'post_service.dart';

/// Firebase service to handle authentication, database, and messaging
class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Web OAuth client ID from google-services.json (client_type 3).
  // Android needs this as serverClientId so Google Sign-In returns an ID token
  // that Firebase Auth can accept.
  static const String _webClientId =
      '630327999300-r4p11s51mgqsokcsos608n2ovs6otlt2.apps.googleusercontent.com';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
    clientId: kIsWeb ? _webClientId : null,
    serverClientId: _webClientId,
  );

  // Get current user
  static User? get currentUser => _auth.currentUser;

  // Get auth instance
  static FirebaseAuth get auth => _auth;

  // Get firestore instance
  static FirebaseFirestore get firestore => _firestore;

  // Get messaging instance
  static FirebaseMessaging get messaging => _messaging;

  /// Sign in with email and password
  static Future<UserCredential?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Sign up with email and password
  static Future<UserCredential?> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Sign in with Google
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      print('🔵 Starting Google Sign-In...');

      UserCredential userCredential;

      // Use different sign-in methods for web vs mobile
      if (kIsWeb) {
        // For web, use Firebase Auth's signInWithPopup directly
        print('🔵 Using Firebase signInWithPopup for web...');
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        googleProvider.addScope('email');
        googleProvider.addScope('profile');
        
        userCredential = await _auth.signInWithPopup(googleProvider);
        print('✅ Firebase sign-in successful: ${userCredential.user?.email}');
      } else {
        // For mobile, use GoogleSignIn package
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

        if (googleUser == null) {
          // User canceled the sign-in
          print('⚠️ User canceled Google Sign-In');
          return null;
        }

        print('✅ Google account selected: ${googleUser.email}');

        // Obtain the auth details from the request
        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        if (googleAuth.idToken == null) {
          throw 'Google Sign-In did not return an ID token. '
              'Confirm the Web client ID is registered in Firebase.';
        }

        // Create a new credential
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        print('🔵 Signing in to Firebase...');
        // Sign in to Firebase with the Google credential
        userCredential = await _auth.signInWithCredential(credential);
        print('✅ Firebase sign-in successful: ${userCredential.user?.email}');
      }

      // Check for existing user by email to connect Google sign-in to existing member
      final user = userCredential.user!;
      final email = user.email!.toLowerCase();
      print('🔍 Checking for existing user with email: $email');

      final existingUserQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (existingUserQuery.docs.isNotEmpty) {
        // Existing user found, connect by creating profile under UID
        final existingDoc = existingUserQuery.docs.first;
        final existingData = existingDoc.data();
        print('✅ Found existing user: ${existingData['displayName']} (${existingData['studentId'] ?? 'no student ID'})');

        // Create/update profile under the Firebase UID
        await _firestore.collection('users').doc(user.uid).set({
          ...existingData,
          'email': email, // Ensure email is set
          'displayName': user.displayName ?? existingData['displayName'],
          'photoUrl': user.photoURL ?? existingData['photoUrl'],
          'uid': user.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // Mark the old document as merged
        await existingDoc.reference.update({
          'mergedToUid': user.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        print('✅ Connected existing user to Firebase UID: $email');

        // Create a welcome post for the connected member
        await PostService.createMemberActivityPost(
          memberUid: user.uid,
          memberName: user.displayName ?? existingData['displayName'] ?? 'A member',
          memberStudentId: existingData['studentId'],
          memberPhotoUrl: user.photoURL ?? existingData['photoUrl'],
          type: 'joined',
        );
        print('✅ Welcome post created for connected member');
      } else {
        // No existing user, create new profile
        print('🔵 No existing user found, creating new profile...');
        await createUserProfile(
          uid: user.uid,
          email: email,
          displayName: user.displayName,
          photoUrl: user.photoURL,
        );
        print('✅ Created new user profile for email: $email');

        // Create a welcome post for the new member
        await PostService.createMemberActivityPost(
          memberUid: user.uid,
          memberName: user.displayName ?? 'A new member',
          memberStudentId: null,
          memberPhotoUrl: user.photoURL,
          type: 'joined',
        );
        print('✅ Welcome post created for new member');
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('❌ Firebase Auth Error: ${e.code} - ${e.message}');
      throw _handleAuthException(e);
    } catch (e) {
      print('❌ Google Sign-In Error: $e');
      throw 'Failed to sign in with Google: ${e.toString()}';
    }
  }

  /// Send phone verification code
  static Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(PhoneAuthCredential) verificationCompleted,
    required Function(FirebaseAuthException) verificationFailed,
    required Function(String verificationId, int? resendToken) codeSent,
    required Function(String) codeAutoRetrievalTimeout,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: verificationCompleted,
      verificationFailed: verificationFailed,
      codeSent: codeSent,
      codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
      timeout: const Duration(seconds: 60),
    );
  }

  /// Verify phone number with SMS code
  static Future<UserCredential> signInWithPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Sign out
  static Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Request notification permissions
  static Future<void> requestNotificationPermissions() async {
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');
    } else if (settings.authorizationStatus ==
        AuthorizationStatus.provisional) {
      print('User granted provisional permission');
    } else {
      print('User declined or has not accepted permission');
    }
  }

  /// Get FCM token for push notifications
  static Future<String?> getFCMToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      print('Error getting FCM token: $e');
      return null;
    }
  }

  /// Listen to FCM token refresh
  static Stream<String> onTokenRefresh() {
    return _messaging.onTokenRefresh;
  }

  /// Create user profile in Firestore
  static Future<void> createUserProfile({
    required String uid,
    required String email,
    String? displayName,
    String? phoneNumber,
    String? photoUrl,
  }) async {
    // Check if email is the superadmin email
    final role = email.toLowerCase() == 'nayeem.ahmad@gmail.com'
        ? 'superadmin'
        : 'member';

    await _firestore.collection('users').doc(uid).set({
      'email': email,
      'displayName': displayName ?? '',
      'phoneNumber': phoneNumber ?? '',
      'photoUrl': photoUrl ?? '',
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Get user profile from Firestore
  static Future<DocumentSnapshot> getUserProfile(String uid) async {
    return await _firestore.collection('users').doc(uid).get();
  }

  /// Update user profile
  static Future<void> updateUserProfile({
    required String uid,
    Map<String, dynamic>? data,
  }) async {
    if (data != null) {
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore.collection('users').doc(uid).update(data);
    }
  }

  /// Upload profile picture to Cloudinary (`prarobdho95/profiles/{uid}`).
  static Future<String?> uploadProfilePicture({
    required String uid,
    Uint8List? imageData,
  }) async {
    try {
      if (imageData == null) {
        throw 'Image data is missing';
      }

      final downloadUrl = await CloudinaryService.uploadBytes(
        bytes: imageData,
        publicId: CloudinaryService.profilePublicId(uid),
        fileName: '$uid.jpg',
      );

      await updateUserProfile(uid: uid, data: {'photoUrl': downloadUrl});
      await _auth.currentUser?.updatePhotoURL(downloadUrl);

      return downloadUrl;
    } catch (e) {
      print('Error uploading profile picture: $e');
      rethrow;
    }
  }

  /// Upload a Home section image to Cloudinary
  static Future<String?> uploadHomeImage({
    required Uint8List data,
    required String fileName,
    String? contentType,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      return await CloudinaryService.uploadBytes(
        bytes: data,
        publicId: CloudinaryService.homePublicId(fileName, timestamp: timestamp),
        fileName: fileName,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Error uploading home image: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  /// Upload a notice banner image to Cloudinary
  static Future<String?> uploadNoticeBanner({
    required Uint8List data,
    required String fileName,
    String? contentType,
  }) async {
    try {
      debugPrint('🔵 Starting Cloudinary upload for: $fileName');
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final downloadUrl = await CloudinaryService.uploadBytes(
        bytes: data,
        publicId: 'notices/${timestamp}_${_publicIdBase(fileName)}',
        fileName: fileName,
      );
      debugPrint('✅ Cloudinary upload complete. URL: $downloadUrl');
      return downloadUrl;
    } catch (e, stackTrace) {
      debugPrint('❌ Error uploading notice banner: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  /// Upload a gallery cover image to Cloudinary
  static Future<String?> uploadGalleryCover(
    String galleryId,
    String fileName,
    List<int> fileBytes,
  ) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      return await CloudinaryService.uploadBytes(
        bytes: Uint8List.fromList(fileBytes),
        publicId: 'galleries/$galleryId/cover/${timestamp}_${_publicIdBase(fileName)}',
        fileName: fileName,
      );
    } catch (e) {
      print('Error uploading gallery cover: $e');
      return null;
    }
  }

  /// Upload gallery media (photo/video) to Cloudinary
  static Future<String?> uploadGalleryMedia(
    String galleryId,
    String fileName,
    List<int> fileBytes,
    dynamic mediaType, // MediaType enum
  ) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final typeString = mediaType.toString().split('.').last;
      return await CloudinaryService.uploadBytes(
        bytes: Uint8List.fromList(fileBytes),
        publicId: 'galleries/$galleryId/media/${timestamp}_${_publicIdBase(fileName)}',
        fileName: fileName,
        resourceType: typeString == 'video' ? 'video' : 'image',
      );
    } catch (e) {
      print('Error uploading gallery media: $e');
      return null;
    }
  }

  static String _publicIdBase(String fileName) {
    final normalized = fileName.toLowerCase().replaceAll(' ', '_');
    final dot = normalized.lastIndexOf('.');
    if (dot <= 0) return normalized;
    return normalized.substring(0, dot);
  }

  /// Handle authentication exceptions
  static String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Wrong password provided.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many requests. Please try again later.';
      case 'operation-not-allowed':
        return 'Operation not allowed. Please contact support.';
      case 'invalid-verification-code':
        return 'Invalid verification code.';
      case 'invalid-verification-id':
        return 'Invalid verification ID.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
}
