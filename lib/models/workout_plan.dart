import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/pst_time.dart';
import 'workout.dart';

class WorkoutPlan {
  final String id;
  final String name;
  final DateTime createdAt;
  final String fitnessLevel;
  final List<String> equipment;
  final bool isActive;
  final String source; // "ai" or "fallback"
  final List<Workout> workouts;

  WorkoutPlan({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.fitnessLevel,
    required this.equipment,
    required this.isActive,
    required this.source,
    required this.workouts,
  });

  static const _dayOrder = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  /// Returns today's workout based on day of week (PST), or null if rest day.
  Workout? get todaysWorkout {
    if (workouts.isEmpty) return null;
    final today = PstTime.todayName();
    try {
      return workouts.firstWhere((w) => w.dayOfWeek == today);
    } catch (_) {
      return null; // rest day
    }
  }

  /// Returns all workout days for the full week (Sun-Sat) in PST.
  List<Map<String, dynamic>> getUpcomingWorkouts({int count = 7}) {
    if (workouts.isEmpty) return [];
    final startOfWeek = PstTime.startOfWeek();

    final result = <Map<String, dynamic>>[];
    for (int i = 0; i < 7; i++) {
      final dayName = _dayOrder[i];
      final workout = workouts.where((w) => w.dayOfWeek == dayName).firstOrNull;
      if (workout != null) {
        result.add({
          'workout': workout,
          'scheduledDate': DateTime(
            startOfWeek.year,
            startOfWeek.month,
            startOfWeek.day + i,
          ),
          'dayName': dayName,
        });
      }
    }
    return result;
  }

  /// All workouts sorted by day of week.
  List<Workout> get workoutsByDay {
    final sorted = List<Workout>.from(workouts);
    sorted.sort((a, b) {
      final aIndex = _dayOrder.indexOf(a.dayOfWeek ?? '');
      final bIndex = _dayOrder.indexOf(b.dayOfWeek ?? '');
      return aIndex.compareTo(bIndex);
    });
    return sorted;
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'createdAt': Timestamp.fromDate(createdAt),
      'fitnessLevel': fitnessLevel,
      'equipment': equipment,
      'isActive': isActive,
      'source': source,
      'workouts': workouts.map((w) => w.toMap()).toList(),
    };
  }

  factory WorkoutPlan.fromMap(String id, Map<String, dynamic> map) {
    return WorkoutPlan(
      id: id,
      name: map['name'] as String? ?? 'Workout Plan',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      fitnessLevel: map['fitnessLevel'] as String,
      equipment: List<String>.from(map['equipment'] as List),
      isActive: map['isActive'] as bool? ?? false,
      source: map['source'] as String? ?? 'ai',
      workouts: (map['workouts'] as List<dynamic>)
          .map((w) => Workout.fromMap(w as Map<String, dynamic>))
          .toList(),
    );
  }

  WorkoutPlan copyWith({
    String? name,
    bool? isActive,
    List<Workout>? workouts,
  }) {
    return WorkoutPlan(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
      fitnessLevel: fitnessLevel,
      equipment: equipment,
      isActive: isActive ?? this.isActive,
      source: source,
      workouts: workouts ?? this.workouts,
    );
  }
}
