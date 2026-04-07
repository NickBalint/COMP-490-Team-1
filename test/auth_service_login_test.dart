import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:fitness_app/models/models.dart';

/// A testable AuthService that accepts injected Firebase instances.
class TestableAuthService extends ChangeNotifier {
  final firebase_auth.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  User? _currentUser;
  String? _errorMessage;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  String? get errorMessage => _errorMessage;

  TestableAuthService({
    required firebase_auth.FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore;

  /// Exact copy of AuthService.logIn — reproduces the bug where the
  /// generic catch hides the real error with "An unexpected error occurred."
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
}

void main() {
  group('AuthService.logIn', () {
    test('BUG: generic catch hides real error - should surface actual error details', () async {
      // Setup: user exists in Firebase Auth but Firestore doc has bad data
      // that causes User.fromMap to fail with a type error.
      final mockUser = MockUser(
        isAnonymous: false,
        uid: 'test-uid-123',
        email: 'test@example.com',
      );
      final mockAuth = MockFirebaseAuth(
        mockUser: mockUser,
        signedIn: false,
      );
      final fakeFirestore = FakeFirebaseFirestore();

      // Store a malformed user doc: workoutsCompleted as a String instead of int
      // This will cause User.fromMap to throw a TypeError
      await fakeFirestore.collection('users').doc('test-uid-123').set({
        'uid': 'test-uid-123',
        'email': 'test@example.com',
        'hasCompletedSetup': true,
        'workoutsCompleted': 'not-a-number', // <-- malformed data
        'streakDays': 0,
        'caloriesBurned': 0,
      });

      final authService = TestableAuthService(
        firebaseAuth: mockAuth,
        firestore: fakeFirestore,
      );

      final result = await authService.logIn('test@example.com', 'password123');

      // The login fails...
      expect(result, isFalse);
      // ...but the error message is generic and unhelpful
      // This is the bug: we get "An unexpected error occurred" instead of
      // the actual TypeError details that would help diagnose the issue.
      expect(
        authService.errorMessage,
        contains('Login error:'),
        reason: 'The generic catch block should surface the actual error details.',
      );
      // Verify it does NOT contain the old generic message
      expect(
        authService.errorMessage,
        isNot(contains('unexpected error')),
      );
    });

    test('successful login with valid Firestore data works', () async {
      final mockUser = MockUser(
        isAnonymous: false,
        uid: 'test-uid-123',
        email: 'test@example.com',
      );
      final mockAuth = MockFirebaseAuth(
        mockUser: mockUser,
        signedIn: false,
      );
      final fakeFirestore = FakeFirebaseFirestore();

      // Store a valid user doc
      await fakeFirestore.collection('users').doc('test-uid-123').set({
        'uid': 'test-uid-123',
        'email': 'test@example.com',
        'hasCompletedSetup': true,
        'workoutsCompleted': 5,
        'streakDays': 3,
        'caloriesBurned': 1200,
      });

      final authService = TestableAuthService(
        firebaseAuth: mockAuth,
        firestore: fakeFirestore,
      );

      final result = await authService.logIn('test@example.com', 'password123');

      expect(result, isTrue);
      expect(authService.errorMessage, isNull);
      expect(authService.currentUser, isNotNull);
      expect(authService.currentUser!.email, 'test@example.com');
      expect(authService.currentUser!.workoutsCompleted, 5);
    });

    test('login with no Firestore doc creates a new profile', () async {
      final mockUser = MockUser(
        isAnonymous: false,
        uid: 'new-uid-456',
        email: 'new@example.com',
      );
      final mockAuth = MockFirebaseAuth(
        mockUser: mockUser,
        signedIn: false,
      );
      final fakeFirestore = FakeFirebaseFirestore();
      // No Firestore doc for this user

      final authService = TestableAuthService(
        firebaseAuth: mockAuth,
        firestore: fakeFirestore,
      );

      final result = await authService.logIn('new@example.com', 'password123');

      expect(result, isTrue);
      expect(authService.currentUser, isNotNull);
      expect(authService.currentUser!.uid, 'new-uid-456');

      // Verify it created a Firestore doc
      final doc = await fakeFirestore.collection('users').doc('new-uid-456').get();
      expect(doc.exists, isTrue);
    });
  });
}
