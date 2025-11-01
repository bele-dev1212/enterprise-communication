import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  User? firebaseUser = FirebaseAuth.instance.currentUser;

  // Check if user is logged in
  Future<UserModel?> getCurrentUser() async {
    try {
      final User? firebaseUser = _auth.currentUser;
      if (firebaseUser != null) {
        final userDoc = await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .get();
        if (userDoc.exists) {
          return UserModel.fromMap(userDoc.data()!);
        } else {
          // Create user document if it doesn't exist
          return await _createUserFromFirebaseUser(firebaseUser);
        }
      }
      return null;
    } catch (e) {
      print('Error getting current user: $e');
      return null;
    }
  }

  // Email/Password Sign In
  Future<UserModel?> signIn(String email, String password) async {
    try {
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email.trim(), password: password);

      if (userCredential.user != null) {
        return await _getOrCreateUserDocument(userCredential.user!);
      }
      return null;
    } catch (e) {
      print('Sign in error: $e');
      throw _handleAuthError(e);
    }
  }

  // Email/Password Sign Up
  Future<UserModel?> signUp({
    required String email,
    required String password,
    required String name,
    required String department,
    required String position,
    bool isAdmin = false, // 🔥 ADD THIS PARAMETER
  }) async {
    try {
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );

      if (userCredential.user != null) {
        // Determine role based on isAdmin parameter
        final String userRole = isAdmin ? 'admin' : 'user';

        // Create user profile
        final user = UserModel(
          id: userCredential.user!.uid,
          email: email.trim(),
          name: name,
          department: department,
          position: position,
          isOnline: true,
          lastSeen: DateTime.now(),
          status: 'Available',
          phone: '',
          location: '',
          skills: [],
          preferences: {},
          language: 'en',
          teams: [],
          role: userRole, // 🔥 SET ROLE BASED ON isAdmin
          imageUrl:
              userCredential.user!.photoURL ??
              'https://example.com/default-avatar.png',
          isSuspended: false,
          // Initialize admin properties
          permissions: isAdmin
              ? [
                  'manage_users',
                  'manage_chats',
                  'view_analytics',
                  'manage_reports',
                  'access_admin_dashboard',
                ]
              : [],
          createdAt: DateTime.now(),
          lastActive: DateTime.now(),
          adminPreferences: {},
          isAdmin: false,
          isActive: true,
        );

        await _firestore.collection('users').doc(user.id).set(user.toMap());

        // Update user profile in Firebase Auth
        await userCredential.user!.updateDisplayName(name);

        return user;
      }
      return null;
    } catch (e) {
      print('Sign up error: $e');
      throw _handleAuthError(e);
    }
  }

  // Google Sign In
  Future<UserModel?> signInWithGoogle() async {
    try {
      // This uses Firebase's built-in Google auth - much simpler
      final GoogleAuthProvider googleProvider = GoogleAuthProvider();

      final UserCredential userCredential = await _auth.signInWithPopup(
        googleProvider,
      );

      if (userCredential.user != null) {
        return await getOrCreateUserFromOAuth(userCredential.user!, 'google');
      }
      return null;
    } catch (e) {
      print('Google sign in error: $e');
      throw _handleAuthError(e);
    }
  }

  // Apple Sign In
  Future<UserModel?> signInWithApple() async {
    try {
      final authorization = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: authorization.identityToken,
        accessToken: authorization.authorizationCode,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(
        oauthCredential,
      );

      if (userCredential.user != null) {
        return await getOrCreateUserFromOAuth(userCredential.user!, 'apple');
      }
      return null;
    } catch (e) {
      print('Apple sign in error: $e');
      throw _handleAuthError(e);
    }
  }

  // Create or get user from OAuth provider
  Future<UserModel> getOrCreateUserFromOAuth(
    User firebaseUser,
    String provider,
  ) async {
    try {
      // Check if user already exists
      final userDoc = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (userDoc.exists) {
        return UserModel.fromMap(userDoc.data()!);
      } else {
        // Create new user from OAuth data
        final user = UserModel(
          id: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          name: firebaseUser.displayName ?? 'User',
          profileImage: firebaseUser.photoURL,
          department: 'General',
          position: 'Employee',
          isOnline: true,
          imageUrl:
              firebaseUser.photoURL ?? 'https://example.com/default-avatar.png',
          lastSeen: DateTime.now(),
          status: 'Available',
          phone: firebaseUser.phoneNumber ?? '',
          location: '',
          skills: [],
          preferences: {'auth_provider': provider},
          language: 'en',
          teams: [],
          role: 'user',
          isSuspended: false,
          // Initialize new admin properties
          permissions: [],
          createdAt: DateTime.now(),
          lastActive: DateTime.now(),
          adminPreferences: {},
          isAdmin: false,
          isActive: true,
        );

        await _firestore.collection('users').doc(user.id).set(user.toMap());
        return user;
      }
    } catch (e) {
      print('Error creating user from OAuth: $e');
      throw Exception('Failed to create user profile');
    }
  }

  // Sign Out
  Future<void> signOut() async {
    try {
      // Update user status to offline
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        await _firestore.collection('users').doc(currentUser.uid).update({
          'isOnline': false,
          'lastSeen': DateTime.now().millisecondsSinceEpoch,
        });
      }

      // Sign out from Firebase
      await _auth.signOut();

      // Sign out from Google
      await _googleSignIn.signOut();

      // Clear shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (e) {
      print('Sign out error: $e');
      throw Exception('Failed to sign out');
    }
  }

  // Password Reset
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      print('Password reset error: $e');
      throw _handleAuthError(e);
    }
  }

  // Update User Profile
  Future<void> updateUserProfile(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).update(user.toMap());
    } catch (e) {
      print('Update profile error: $e');
      throw Exception('Failed to update profile');
    }
  }

  // Update User Status
  Future<void> updateUserStatus(
    String userId,
    bool isOnline, {
    String? status,
  }) async {
    try {
      final updateData = {
        'isOnline': isOnline,
        'lastSeen': DateTime.now().millisecondsSinceEpoch,
      };

      if (status != null) {
        updateData['status'] = status;
      }

      await _firestore.collection('users').doc(userId).update(updateData);
    } catch (e) {
      print('Update status error: $e');
    }
  }

  // Change Password
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      final user = _auth.currentUser;
      if (user != null && user.email != null) {
        // Re-authenticate user
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: currentPassword,
        );

        await user.reauthenticateWithCredential(credential);
        await user.updatePassword(newPassword);
      }
    } catch (e) {
      print('Change password error: $e');
      throw _handleAuthError(e);
    }
  }

  // Delete Account
  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        // Delete user data from Firestore
        await _firestore.collection('users').doc(user.uid).delete();

        // Delete user from Firebase Auth
        await user.delete();
      }
    } catch (e) {
      print('Delete account error: $e');
      throw Exception('Failed to delete account');
    }
  }

  // Verify Email
  Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
    } catch (e) {
      print('Email verification error: $e');
      throw Exception('Failed to send verification email');
    }
  }

  // Check if email is verified
  Future<bool> isEmailVerified() async {
    final user = _auth.currentUser;
    return user != null && user.emailVerified;
  }

  // Get user by ID
  Future<UserModel?> getUserById(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        return UserModel.fromMap(userDoc.data()!);
      }
      return null;
    } catch (e) {
      print('Get user by ID error: $e');
      return null;
    }
  }

  // Search users
  Stream<List<UserModel>> searchUsers(String query) {
    return _firestore
        .collection('users')
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThan: query + 'z')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()))
              .toList(),
        );
  }

  // Get all users (for admin)
  Stream<List<UserModel>> getAllUsers() {
    return _firestore
        .collection('users')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()))
              .toList(),
        );
  }

  // Helper Methods
  Future<UserModel> _getOrCreateUserDocument(User firebaseUser) async {
    final userDoc = await _firestore
        .collection('users')
        .doc(firebaseUser.uid)
        .get();

    if (userDoc.exists) {
      return UserModel.fromMap(userDoc.data()!);
    } else {
      return await _createUserFromFirebaseUser(firebaseUser);
    }
  }

  Future<UserModel> _createUserFromFirebaseUser(User firebaseUser) async {
    final user = UserModel(
      id: firebaseUser.uid,
      imageUrl:
          firebaseUser.photoURL ?? 'https://example.com/default-avatar.png',
      email: firebaseUser.email ?? '',
      name: firebaseUser.displayName ?? 'User',
      profileImage: firebaseUser.photoURL,
      department: 'General',
      position: 'Employee',
      isOnline: true,
      lastSeen: DateTime.now(),
      status: 'Available',
      phone: firebaseUser.phoneNumber ?? '',
      location: '',
      skills: [],
      preferences: {},
      language: 'en',
      teams: [],
      role: 'user',
      isAdmin: false, // ← Provide default value
      isActive: true,
    );

    await _firestore.collection('users').doc(user.id).set(user.toMap());
    return user;
  }

  String _handleAuthError(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Invalid email address';
        case 'user-disabled':
          return 'This account has been disabled';
        case 'user-not-found':
          return 'No account found with this email';
        case 'wrong-password':
          return 'Incorrect password';
        case 'email-already-in-use':
          return 'An account already exists with this email';
        case 'weak-password':
          return 'Password is too weak';
        case 'operation-not-allowed':
          return 'This operation is not allowed';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later';
        case 'network-request-failed':
          return 'Network error. Please check your connection';
        default:
          return 'An error occurred. Please try again';
      }
    }
    return 'An unexpected error occurred';
  }

  // Get authentication state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get user changes stream
  Stream<User?> get userChanges => _auth.userChanges();

  // Check if user is admin
  Future<bool> isUserAdmin(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final user = UserModel.fromMap(userDoc.data()!);
        return user.role == 'admin';
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Update user role (admin only)
  Future<void> updateUserRole(String userId, String role) async {
    try {
      await _firestore.collection('users').doc(userId).update({'role': role});
    } catch (e) {
      print('Update user role error: $e');
      throw Exception('Failed to update user role');
    }
  }
}
