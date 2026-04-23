import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../utils/pst_time.dart';
import 'notification_service.dart';

class WorkoutService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _uid;
  WorkoutPlan? _activePlan;
  WorkoutSession? _activeSession; // currently running workout
  bool _isLoading = false;

  WorkoutPlan? get activePlan => _activePlan;
  WorkoutSession? get activeSession => _activeSession;
  bool get isLoading => _isLoading;
  bool get hasPlan => _activePlan != null;
  bool get hasActiveSession => _activeSession != null;

  Workout? get todaysWorkout => _activePlan?.todaysWorkout;

  List<Map<String, dynamic>> get upcomingWorkouts =>
      _activePlan?.getUpcomingWorkouts(count: 5) ?? [];

  /// Called when auth state changes (login/logout).
  void setUser(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    if (uid != null) {
      loadActivePlan();
    } else {
      _activePlan = null;
      _activeSession = null;
      notifyListeners();
    }
  }

  CollectionReference<Map<String, dynamic>> get _plansRef {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('workoutPlans');
  }

  CollectionReference<Map<String, dynamic>> get _sessionsRef {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('workoutSessions');
  }

  // ─── Plan Management ─────────────────────────────────────

  /// Loads the user's active workout plan from Firestore.
  Future<void> loadActivePlan() async {
    if (_uid == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _plansRef
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        _activePlan = WorkoutPlan.fromMap(doc.id, doc.data());
      } else {
        _activePlan = null;
      }
    } catch (e) {
      debugPrint('Error loading active plan: $e');
      _activePlan = null;
    }

    // Also load any active/paused session
    await loadActiveSession();

    _isLoading = false;
    notifyListeners();
  }

  /// Saves a new workout plan and deactivates the previous active plan.
  Future<void> savePlan(WorkoutPlan plan) async {
    if (_uid == null) return;

    final batch = _firestore.batch();

    // Deactivate current active plans
    final activeSnapshot =
        await _plansRef.where('isActive', isEqualTo: true).get();

    for (final doc in activeSnapshot.docs) {
      batch.update(doc.reference, {'isActive': false});
    }

    // Save new plan as active
    final newDocRef = _plansRef.doc();
    batch.set(newDocRef, plan.toMap());

    await batch.commit();

    // Update local state with Firestore doc ID
    _activePlan = WorkoutPlan.fromMap(newDocRef.id, plan.toMap());

    // Reschedule notifications for the new plan
    try {
      await NotificationService().scheduleWorkoutReminders(_activePlan);
    } catch (e) {
      debugPrint('Failed to schedule notifications: $e');
    }

    notifyListeners();
  }

  /// Deletes the current active plan and all its associated sessions from Firestore.
  Future<void> deleteActivePlanAndSessions() async {
    if (_uid == null || _activePlan == null) return;

    final planId = _activePlan!.id;
    final batch = _firestore.batch();

    // Delete all sessions for this plan
    final sessionsSnapshot = await _sessionsRef
        .where('planId', isEqualTo: planId)
        .get();
    for (final doc in sessionsSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // Delete the plan itself
    batch.delete(_plansRef.doc(planId));

    await batch.commit();

    _activePlan = null;
    _activeSession = null;

    // Cancel notifications since there's no plan
    try {
      await NotificationService().cancelAll();
    } catch (e) {
      debugPrint('Failed to cancel notifications: $e');
    }

    notifyListeners();
  }

  /// Returns all plans for history, newest first.
  Future<List<WorkoutPlan>> getPlanHistory() async {
    if (_uid == null) return [];

    final snapshot =
        await _plansRef.orderBy('createdAt', descending: true).get();

    return snapshot.docs
        .map((doc) => WorkoutPlan.fromMap(doc.id, doc.data()))
        .toList();
  }

  // ─── Session Tracking ────────────────────────────────────

  /// Loads any active or paused session from Firestore on startup.
  Future<void> loadActiveSession() async {
    if (_uid == null) return;

    try {
      // Check for active or paused sessions
      final snapshot = await _sessionsRef
          .where('status', whereIn: ['active', 'paused'])
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        _activeSession = WorkoutSession.fromMap(doc.id, doc.data());
      } else {
        _activeSession = null;
      }
    } catch (e) {
      debugPrint('Error loading active session: $e');
      _activeSession = null;
    }
  }

  /// Starts a workout session. Returns the session ID.
  Future<String> startSession(Workout workout) async {
    if (_uid == null || _activePlan == null) {
      throw Exception('No active plan or user');
    }

    final now = DateTime.now();
    final session = WorkoutSession(
      id: '',
      planId: _activePlan!.id,
      workoutId: workout.id,
      workoutName: workout.name,
      caloriesBurn: workout.caloriesBurn,
      startedAt: now,
      lastResumedAt: now,
      status: 'active',
    );

    final docRef = await _sessionsRef.add(session.toMap());

    _activeSession = WorkoutSession(
      id: docRef.id,
      planId: session.planId,
      workoutId: session.workoutId,
      workoutName: session.workoutName,
      caloriesBurn: session.caloriesBurn,
      startedAt: session.startedAt,
      lastResumedAt: session.lastResumedAt,
      status: 'active',
    );

    notifyListeners();
    return docRef.id;
  }

  /// Pauses the active workout session. Saves accumulated elapsed time.
  Future<void> pauseSession() async {
    if (_uid == null || _activeSession == null || !_activeSession!.isActive) {
      return;
    }

    final now = DateTime.now();
    final resumedAt = _activeSession!.lastResumedAt ?? _activeSession!.startedAt;
    final additionalSeconds = now.difference(resumedAt).inSeconds;
    final totalElapsed = _activeSession!.elapsedSeconds + additionalSeconds;

    await _sessionsRef.doc(_activeSession!.id).update({
      'status': 'paused',
      'elapsedSeconds': totalElapsed,
    });

    _activeSession = WorkoutSession(
      id: _activeSession!.id,
      planId: _activeSession!.planId,
      workoutId: _activeSession!.workoutId,
      workoutName: _activeSession!.workoutName,
      caloriesBurn: _activeSession!.caloriesBurn,
      startedAt: _activeSession!.startedAt,
      lastResumedAt: _activeSession!.lastResumedAt,
      elapsedSeconds: totalElapsed,
      status: 'paused',
    );

    notifyListeners();
  }

  /// Resumes a paused workout session.
  Future<void> resumeSession() async {
    if (_uid == null || _activeSession == null || !_activeSession!.isPaused) {
      return;
    }

    final now = DateTime.now();

    await _sessionsRef.doc(_activeSession!.id).update({
      'status': 'active',
      'lastResumedAt': Timestamp.fromDate(now),
    });

    _activeSession = WorkoutSession(
      id: _activeSession!.id,
      planId: _activeSession!.planId,
      workoutId: _activeSession!.workoutId,
      workoutName: _activeSession!.workoutName,
      caloriesBurn: _activeSession!.caloriesBurn,
      startedAt: _activeSession!.startedAt,
      lastResumedAt: now,
      elapsedSeconds: _activeSession!.elapsedSeconds,
      status: 'active',
    );

    notifyListeners();
  }

  /// Completes the active workout session (from active or paused state).
  Future<void> completeSession() async {
    if (_uid == null || _activeSession == null) return;

    final now = DateTime.now();
    int totalElapsed = _activeSession!.elapsedSeconds;

    // If currently active (not paused), add the running time
    if (_activeSession!.isActive) {
      final resumedAt =
          _activeSession!.lastResumedAt ?? _activeSession!.startedAt;
      totalElapsed += now.difference(resumedAt).inSeconds;
    }

    final calories = _activeSession!.caloriesBurn;

    // Calculate streak — don't let failure prevent the completion update
    int streakDays;
    try {
      streakDays = await _calculateStreak();
    } catch (e) {
      debugPrint('Streak calculation failed, defaulting to 1: $e');
      streakDays = 1;
    }

    // Batch both updates for atomicity — ensures refreshUser() sees all changes
    final batch = _firestore.batch();
    batch.update(_sessionsRef.doc(_activeSession!.id), {
      'completedAt': Timestamp.fromDate(now),
      'elapsedSeconds': totalElapsed,
      'status': 'completed',
    });
    batch.update(_firestore.collection('users').doc(_uid), {
      'workoutsCompleted': FieldValue.increment(1),
      'caloriesBurned': FieldValue.increment(calories),
      'streakDays': streakDays,
    });
    await batch.commit();

    _activeSession = null;
    notifyListeners();
  }

  /// Calculates the current streak (consecutive days with a completed session)
  /// using PST timezone.
  Future<int> _calculateStreak() async {
    if (_uid == null) return 0;

    final snapshot = await _sessionsRef
        .where('status', isEqualTo: 'completed')
        .orderBy('startedAt', descending: true)
        .limit(60)
        .get();

    if (snapshot.docs.isEmpty) return 1; // today counts as day 1

    final completedDates = <DateTime>{};
    for (final doc in snapshot.docs) {
      final ts = doc.data()['startedAt'] as Timestamp;
      completedDates.add(PstTime.toPstDate(ts.toDate()));
    }

    // Add today (PST) since we're about to complete a workout
    completedDates.add(PstTime.startOfDay());

    int streak = 0;
    var checkDate = PstTime.startOfDay();
    while (completedDates.contains(checkDate)) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Cancels/stops the active workout session without completing it.
  Future<void> cancelSession() async {
    if (_uid == null || _activeSession == null) return;

    final now = DateTime.now();
    int totalElapsed = _activeSession!.elapsedSeconds;

    if (_activeSession!.isActive) {
      final resumedAt =
          _activeSession!.lastResumedAt ?? _activeSession!.startedAt;
      totalElapsed += now.difference(resumedAt).inSeconds;
    }

    await _sessionsRef.doc(_activeSession!.id).update({
      'completedAt': Timestamp.fromDate(now),
      'elapsedSeconds': totalElapsed,
      'status': 'cancelled',
    });

    _activeSession = null;
    notifyListeners();
  }

  /// Skips a workout for today. Resets streak to 0, does not count towards
  /// calories or workouts. No active session needed — creates a 'skipped' record.
  Future<void> skipWorkout(Workout workout) async {
    if (_uid == null || _activePlan == null) return;

    final now = DateTime.now();
    final session = WorkoutSession(
      id: '',
      planId: _activePlan!.id,
      workoutId: workout.id,
      workoutName: workout.name,
      caloriesBurn: 0,
      startedAt: now,
      completedAt: now,
      status: 'skipped',
    );

    await _sessionsRef.add(session.toMap());

    // Reset streak to 0
    await _firestore.collection('users').doc(_uid).update({
      'streakDays': 0,
    });

    notifyListeners();
  }

  /// Cancels a skip for a workout today — deletes the skipped session record.
  Future<void> cancelSkip(String workoutId) async {
    if (_uid == null) return;

    // Query skipped sessions for this workout, filter today's in code
    final snapshot = await _sessionsRef
        .where('workoutId', isEqualTo: workoutId)
        .where('status', isEqualTo: 'skipped')
        .get();

    final now = DateTime.now();
    for (final doc in snapshot.docs) {
      final ts = doc.data()['startedAt'] as Timestamp;
      if (PstTime.isSamePstDay(ts.toDate(), now)) {
        await doc.reference.delete();
      }
    }

    notifyListeners();
  }

  /// Returns session statuses for the current week (Sun-Sat in PST).
  /// Resets automatically when a new week starts.
  /// Returns a map of workoutId -> {status, elapsedSeconds}.
  Future<Map<String, Map<String, dynamic>>> getWeekSessionStatuses() async {
    if (_uid == null) return {};

    final weekStart = PstTime.startOfWeek();

    // Query recent sessions (last 10 days covers any week boundary)
    final cutoff = DateTime.now().subtract(const Duration(days: 10));
    final snapshot = await _sessionsRef
        .where('startedAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .get(const GetOptions(source: Source.server));

    final statuses = <String, Map<String, dynamic>>{};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final workoutId = data['workoutId'] as String;
      final status = data['status'] as String? ?? 'active';
      final elapsed = data['elapsedSeconds'] as int? ?? 0;

      final sessionTime = (data['startedAt'] as Timestamp).toDate();
      final sessionPstDate = PstTime.toPstDate(sessionTime);
      final dayOffset = sessionPstDate.difference(weekStart).inDays;
      if (dayOffset < 0 || dayOffset > 6) continue; // outside current week

      // Priority: completed > skipped > active/paused > cancelled
      final existing = statuses[workoutId]?['status'] as String?;
      if (existing == null ||
          status == 'completed' ||
          (status == 'skipped' && existing != 'completed') ||
          (status == 'active' && existing == 'cancelled') ||
          (status == 'paused' && existing == 'cancelled')) {
        statuses[workoutId] = {'status': status, 'elapsedSeconds': elapsed};
      }
    }
    return statuses;
  }

  /// Returns recent workout sessions, newest first.
  Future<List<WorkoutSession>> getSessionHistory({int limit = 20}) async {
    if (_uid == null) return [];

    final snapshot = await _sessionsRef
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => WorkoutSession.fromMap(doc.id, doc.data()))
        .toList();
  }

  /// Returns sessions for a specific workout.
  Future<List<WorkoutSession>> getSessionsForWorkout(String workoutId) async {
    if (_uid == null) return [];

    // Single-field where avoids needing a composite index
    final snapshot = await _sessionsRef
        .where('workoutId', isEqualTo: workoutId)
        .get(const GetOptions(source: Source.server));

    final sessions = snapshot.docs
        .map((doc) => WorkoutSession.fromMap(doc.id, doc.data()))
        .toList();

    // Sort in memory instead of Firestore (newest first)
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return sessions;
  }

  /// Returns today's session status for a specific workout (completed/skipped/null).
  /// Uses only single-field queries — no composite index needed.
  Future<WorkoutSession?> getTodaySessionForWorkout(String workoutId) async {
    if (_uid == null) return null;

    // Query completed sessions from server
    final completedSnap = await _sessionsRef
        .where('status', isEqualTo: 'completed')
        .get(const GetOptions(source: Source.server));

    final now = DateTime.now();
    for (final doc in completedSnap.docs) {
      final data = doc.data();
      if (data['workoutId'] == workoutId) {
        final ts = (data['startedAt'] as Timestamp).toDate();
        if (PstTime.isSamePstDay(ts, now)) {
          return WorkoutSession.fromMap(doc.id, data);
        }
      }
    }

    // Check skipped sessions
    final skippedSnap = await _sessionsRef
        .where('status', isEqualTo: 'skipped')
        .get(const GetOptions(source: Source.server));

    for (final doc in skippedSnap.docs) {
      final data = doc.data();
      if (data['workoutId'] == workoutId) {
        final ts = (data['startedAt'] as Timestamp).toDate();
        if (PstTime.isSamePstDay(ts, now)) {
          return WorkoutSession.fromMap(doc.id, data);
        }
      }
    }

    return null;
  }

  // ─── Static Fallback ─────────────────────────────────────

  static const _allDays = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static List<Workout> getFallbackWorkouts(
      String fitnessLevel, List<String> equipment) {
    List<Workout> allWorkouts = _mockWorkouts();

    List<Workout> filtered = allWorkouts.where((workout) {
      if (fitnessLevel == 'Beginner') {
        return workout.difficulty == 'Beginner' ||
            workout.difficulty == 'Intermediate';
      } else if (fitnessLevel == 'Intermediate') {
        return true;
      } else {
        return workout.difficulty == 'Intermediate' ||
            workout.difficulty == 'Advanced';
      }
    }).toList();

    if (equipment.contains('Dumbbells')) {
      filtered.sort((a, b) {
        if (a.category == 'Strength' && b.category != 'Strength') return -1;
        if (a.category != 'Strength' && b.category == 'Strength') return 1;
        return 0;
      });
    }

    // Determine workout days based on fitness level, ensuring today is included
    final todayIndex = PstTime.todayIndex();

    int numWorkoutDays;
    if (fitnessLevel == 'Beginner') {
      numWorkoutDays = 3;
    } else if (fitnessLevel == 'Intermediate') {
      numWorkoutDays = 4;
    } else {
      numWorkoutDays = 5;
    }

    // Pick evenly spaced days, always including today
    final workoutDays = _pickWorkoutDays(todayIndex, numWorkoutDays);

    // Assign days to fallback workouts
    return filtered.take(workoutDays.length).toList().asMap().entries.map((entry) {
      final w = entry.value;
      return Workout(
        id: w.id,
        name: w.name,
        description: w.description,
        durationMinutes: w.durationMinutes,
        difficulty: w.difficulty,
        category: w.category,
        exercises: w.exercises,
        imageIcon: w.imageIcon,
        caloriesBurn: w.caloriesBurn,
        dayOfWeek: workoutDays[entry.key],
      );
    }).toList();
  }

  /// Picks evenly spaced workout days across Sun-Sat, always including today.
  static List<String> _pickWorkoutDays(int todayIndex, int count) {
    if (count >= 7) return List.from(_allDays);

    final spacing = 7 / count;
    final days = <int>{};
    days.add(todayIndex);

    // Fill remaining days spaced evenly from today
    for (int i = 1; days.length < count; i++) {
      final dayIndex = (todayIndex + (spacing * i).round()) % 7;
      days.add(dayIndex);
    }

    // Sort by day order (Sun-Sat) and convert to names
    final sorted = days.toList()..sort();
    return sorted.map((i) => _allDays[i]).toList();
  }

  static List<Workout> _mockWorkouts() {
    return [
      Workout(
        id: 'mock_1',
        name: 'Full Body Burn',
        description:
            'A comprehensive workout targeting all major muscle groups',
        durationMinutes: 45,
        difficulty: 'Intermediate',
        category: 'Strength',
        imageIcon: '🏋️',
        caloriesBurn: 350,
        exercises: [
          Exercise(name: 'Squats', sets: 3, reps: 12),
          Exercise(name: 'Push-ups', sets: 3, reps: 15),
          Exercise(name: 'Lunges', sets: 3, reps: 10),
          Exercise(name: 'Plank', sets: 3, reps: 1, durationSeconds: 45),
          Exercise(name: 'Burpees', sets: 3, reps: 10),
        ],
      ),
      Workout(
        id: 'mock_2',
        name: 'HIIT Cardio Blast',
        description:
            'High-intensity interval training to maximize calorie burn',
        durationMinutes: 30,
        difficulty: 'Advanced',
        category: 'Cardio',
        imageIcon: '🔥',
        caloriesBurn: 400,
        exercises: [
          Exercise(name: 'Jumping Jacks', sets: 4, reps: 30),
          Exercise(name: 'Mountain Climbers', sets: 4, reps: 20),
          Exercise(name: 'High Knees', sets: 4, reps: 30),
          Exercise(name: 'Box Jumps', sets: 4, reps: 15),
        ],
      ),
      Workout(
        id: 'mock_3',
        name: 'Core Crusher',
        description: 'Strengthen and define your core muscles',
        durationMinutes: 25,
        difficulty: 'Beginner',
        category: 'Core',
        imageIcon: '🎯',
        caloriesBurn: 200,
        exercises: [
          Exercise(name: 'Crunches', sets: 3, reps: 20),
          Exercise(name: 'Russian Twists', sets: 3, reps: 15),
          Exercise(name: 'Leg Raises', sets: 3, reps: 12),
          Exercise(name: 'Bicycle Crunches', sets: 3, reps: 20),
        ],
      ),
      Workout(
        id: 'mock_4',
        name: 'Upper Body Power',
        description: 'Build strength in your arms, chest, and back',
        durationMinutes: 40,
        difficulty: 'Intermediate',
        category: 'Strength',
        imageIcon: '💪',
        caloriesBurn: 300,
        exercises: [
          Exercise(
              name: 'Dumbbell Press',
              sets: 4,
              reps: 10,
              equipment: 'Dumbbells'),
          Exercise(
              name: 'Bent Over Rows',
              sets: 4,
              reps: 12,
              equipment: 'Dumbbells'),
          Exercise(name: 'Tricep Dips', sets: 3, reps: 15),
          Exercise(
              name: 'Bicep Curls',
              sets: 3,
              reps: 12,
              equipment: 'Dumbbells'),
        ],
      ),
      Workout(
        id: 'mock_5',
        name: 'Yoga Flow',
        description: 'Improve flexibility and mindfulness',
        durationMinutes: 35,
        difficulty: 'Beginner',
        category: 'Flexibility',
        imageIcon: '🧘',
        caloriesBurn: 150,
        exercises: [
          Exercise(name: 'Sun Salutation', sets: 5, reps: 1),
          Exercise(
              name: 'Warrior Pose', sets: 2, reps: 1, durationSeconds: 60),
          Exercise(
              name: 'Downward Dog', sets: 3, reps: 1, durationSeconds: 45),
          Exercise(
              name: "Child's Pose", sets: 2, reps: 1, durationSeconds: 60),
        ],
      ),
    ];
  }
}
