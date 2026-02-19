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
  String? get errorMessage => _errorMessage;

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
    } catch (e) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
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
    } catch (e) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
      notifyListeners();
      return false;
    }
  }

  /// Log out the current user.
  Future<void> logOut() async {
    await _firebaseAuth.signOut();
    _currentUser = null;
    _errorMessage = null;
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
        workoutsCompleted: 3, // Mock initial data
        streakDays: 5,
        caloriesBurned: 1250,
      );

      // Update Firestore
      await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .update(_currentUser!.toMap());

      notifyListeners();
    }
  }

  /// Update user stats in Firestore.
  Future<void> updateStats({
    int? workoutsCompleted,
    int? streakDays,
    int? caloriesBurned,
  }) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        workoutsCompleted: workoutsCompleted ?? _currentUser!.workoutsCompleted,
        streakDays: streakDays ?? _currentUser!.streakDays,
        caloriesBurned: caloriesBurned ?? _currentUser!.caloriesBurned,
      );

      // Update Firestore
      await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .update(_currentUser!.toMap());

      notifyListeners();
    }
  }
}
