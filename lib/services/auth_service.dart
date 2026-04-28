import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class AuthService extends ChangeNotifier {
  final firebase_auth.FirebaseAuth _firebaseAuth =
      firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _currentUser;
  String? _errorMessage;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isInitialized => _initialized;
  String? get errorMessage => _errorMessage;
  bool _initialized = false;

  /// Checks if a user is already signed in (persisted session).
  /// Call this once at app startup.
  Future<void> init() async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser != null) {
      // User session persisted — fetch profile from Firestore
      try {
        final doc = await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .get();

        if (doc.exists) {
          _currentUser = User.fromMap(doc.data()!);
        } else {
          _currentUser = User(
            uid: firebaseUser.uid,
            email: firebaseUser.email ?? '',
          );
        }
      } catch (e) {
        debugPrint('Error restoring user session: $e');
      }
    }
    _initialized = true;
    notifyListeners();
  }

  /// Sign up with email and password.
  /// Creates a Firebase Auth user and a Firestore user document.
  Future<bool> signUp(String email, String password) async {
    try {
      _errorMessage = null;

      // Create Firebase Auth user
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (credential.user == null) {
        _errorMessage = 'Sign up failed. Please try again.';
        notifyListeners();
        return false;
      }

      // Create user model
      final user = User(
        uid: credential.user!.uid,
        email: email.trim(),
      );

      // Store user profile in Firestore
      await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .set(user.toMap());

      // Send Firebase's default email verification link
      try {
        await credential.user!.sendEmailVerification();
      } catch (e) {
        debugPrint('Failed to send verification email: $e');
        // Non-fatal — user can resend from the verification screen
      }

      _currentUser = user;
      notifyListeners();
      return true;
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          _errorMessage = 'An account already exists with this email.';
          break;
        case 'invalid-email':
          _errorMessage = 'Please enter a valid email address.';
          break;
        case 'weak-password':
          _errorMessage = 'Password is too weak. Use at least 6 characters.';
          break;
        default:
          _errorMessage = 'Sign up failed: ${e.message}';
      }
      notifyListeners();
      return false;
    } catch (e, stackTrace) {
      debugPrint('Sign-up error: $e\n$stackTrace');
      _errorMessage = 'Sign-up error: $e';
      notifyListeners();
      return false;
    }
  }

  /// Log in with email and password.
  /// Authenticates via Firebase Auth and fetches user profile from Firestore.
  Future<bool> logIn(String email, String password) async {
    try {
      _errorMessage = null;

      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (credential.user == null) {
        _errorMessage = 'Login failed. Please try again.';
        notifyListeners();
        return false;
      }

      // Fetch user profile from Firestore
      final doc = await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      if (doc.exists) {
        _currentUser = User.fromMap(doc.data()!);
      } else {
        // User exists in Auth but not Firestore — create profile
        _currentUser = User(
          uid: credential.user!.uid,
          email: credential.user!.email ?? email.trim(),
        );
        await _firestore
            .collection('users')
            .doc(credential.user!.uid)
            .set(_currentUser!.toMap());
      }

      notifyListeners();
      return true;
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          _errorMessage = 'No account found with this email.';
          break;
        case 'wrong-password':
          _errorMessage = 'Incorrect password. Please try again.';
          break;
        case 'invalid-email':
          _errorMessage = 'Please enter a valid email address.';
          break;
        case 'user-disabled':
          _errorMessage = 'This account has been disabled.';
          break;
        case 'invalid-credential':
          _errorMessage = 'Invalid email or password.';
          break;
        default:
          _errorMessage = 'Login failed: ${e.message}';
      }
      notifyListeners();
      return false;
    } catch (e, stackTrace) {
      debugPrint('Login error: $e\n$stackTrace');
      _errorMessage = 'Login error: $e';
      notifyListeners();
      return false;
    }
  }

  /// Whether the currently signed-in Firebase Auth user has verified their email.
  /// Returns false if no user is signed in.
  bool get isEmailVerified =>
      _firebaseAuth.currentUser?.emailVerified ?? false;

  /// Reloads the Firebase Auth user from the server so isEmailVerified
  /// reflects the latest state (e.g. after the user clicks the verification link).
  /// Returns true if the email is verified after the reload.
  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return false;
    try {
      await user.reload();
      notifyListeners();
      return _firebaseAuth.currentUser?.emailVerified ?? false;
    } catch (e) {
      debugPrint('reloadAndCheckEmailVerified error: $e');
      return user.emailVerified;
    }
  }

  /// (Re)send the email verification link to the currently signed-in user.
  /// Returns null on success or an error message on failure.
  Future<String?> sendVerificationEmail() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return 'You must be signed in to verify your email.';
    if (user.emailVerified) return 'Your email is already verified.';
    try {
      await user.sendEmailVerification();
      return null;
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'too-many-requests':
          return 'Too many requests. Please wait a minute before retrying.';
        default:
          return 'Failed to send verification email: ${e.message}';
      }
    } catch (e) {
      debugPrint('sendVerificationEmail error: $e');
      return 'Error: $e';
    }
  }

  /// Send a password reset email.
  /// Returns null on success, or an error message string on failure.
  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return 'No account found with this email.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        default:
          return 'Failed to send reset email: ${e.message}';
      }
    } catch (e, stackTrace) {
      debugPrint('Password reset error: $e\n$stackTrace');
      return 'Error: $e';
    }
  }

  /// Update the user's photo URL in Firestore.
  Future<void> updatePhotoUrl(String? photoUrl) async {
    if (_currentUser == null) return;

    _currentUser = _currentUser!.copyWith(photoUrl: photoUrl);
    await _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .update({'photoUrl': photoUrl});

    notifyListeners();
  }

  /// Log out the current user.
  Future<void> logOut() async {
    await _firebaseAuth.signOut();
    _currentUser = null;
    _errorMessage = null;
    _notificationsEnabled = false;
    _darkModeEnabled = false;
    notifyListeners();
  }

  /// Complete user setup by saving fitness level and equipment to Firestore.
  Future<void> completeSetup({
    required String fitnessLevel,
    required List<String> equipment,
  }) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        fitnessLevel: fitnessLevel,
        equipment: equipment,
        hasCompletedSetup: true,
      );

      // Update Firestore
      await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .update(_currentUser!.toMap());

      notifyListeners();
    }
  }

  /// Update the user's fitness level and/or equipment in Firestore.
  Future<void> updateProfile({
    String? fitnessLevel,
    List<String>? equipment,
  }) async {
    if (_currentUser == null) return;

    _currentUser = _currentUser!.copyWith(
      fitnessLevel: fitnessLevel ?? _currentUser!.fitnessLevel,
      equipment: equipment ?? _currentUser!.equipment,
    );

    await _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .update({
      if (fitnessLevel != null) 'fitnessLevel': fitnessLevel,
      if (equipment != null) 'equipment': equipment,
    });

    notifyListeners();
  }

  // ─── Preferences (stored in Firestore, managed outside User model) ───

  bool _notificationsEnabled = false;
  bool _darkModeEnabled = false;

  bool get notificationsEnabled => _notificationsEnabled;
  bool get darkModeEnabled => _darkModeEnabled;

  /// Loads notification and dark mode preferences from Firestore.
  Future<void> loadPreferences() async {
    if (_currentUser == null) return;
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        _notificationsEnabled = data['notificationsEnabled'] ?? false;
        _darkModeEnabled = data['darkModeEnabled'] ?? false;
      }
    } catch (e) {
      debugPrint('Error loading preferences: $e');
    }
  }

  /// Toggle notifications preference in Firestore.
  Future<void> toggleNotifications(bool enabled) async {
    if (_currentUser == null) return;

    _notificationsEnabled = enabled;
    notifyListeners();

    await _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .update({'notificationsEnabled': enabled});
  }

  /// Toggle dark mode preference in Firestore.
  Future<void> setDarkMode(bool enabled) async {
    if (_currentUser == null) return;

    _darkModeEnabled = enabled;
    notifyListeners();

    await _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .update({'darkModeEnabled': enabled});
  }

  /// Re-fetch the user document from Firestore to get latest stats.
  Future<void> refreshUser() async {
    if (_currentUser == null) return;

    final doc = await _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .get();

    if (doc.exists) {
      _currentUser = User.fromMap(doc.data()!);
      notifyListeners();
    }
  }
}
