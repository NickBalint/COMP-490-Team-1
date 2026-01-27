import 'package:flutter/foundation.dart';
import '../models/models.dart';

class AuthService extends ChangeNotifier {
  final Map<String, User> _users = {};
  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  // Sign up - stores user in memory
  bool signUp(String username, String password) {
    if (_users.containsKey(username)) {
      return false; // Username already exists
    }
    _users[username] = User(username: username, password: password);
    return true;
  }

  // Log in - validates against stored users
  bool logIn(String username, String password) {
    final user = _users[username];
    if (user != null && user.password == password) {
      _currentUser = user;
      notifyListeners();
      return true;
    }
    return false;
  }

  // Log out
  void logOut() {
    _currentUser = null;
    notifyListeners();
  }

  // Update user setup completion
  void completeSetup({
    required String fitnessLevel,
    required List<String> equipment,
  }) {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        fitnessLevel: fitnessLevel,
        equipment: equipment,
        hasCompletedSetup: true,
        workoutsCompleted: 3, // Mock initial data
        streakDays: 5,
        caloriesBurned: 1250,
      );
      _users[_currentUser!.username] = _currentUser!;
      notifyListeners();
    }
  }

  // Update user stats
  void updateStats({int? workoutsCompleted, int? streakDays, int? caloriesBurned}) {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        workoutsCompleted: workoutsCompleted ?? _currentUser!.workoutsCompleted,
        streakDays: streakDays ?? _currentUser!.streakDays,
        caloriesBurned: caloriesBurned ?? _currentUser!.caloriesBurned,
      );
      _users[_currentUser!.username] = _currentUser!;
      notifyListeners();
    }
  }
}
