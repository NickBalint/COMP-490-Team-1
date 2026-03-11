import 'package:cloud_firestore/cloud_firestore.dart';

class WorkoutSession {
  final String id;
  final String planId;
  final String workoutId;
  final String workoutName;
  final int caloriesBurn;
  final DateTime startedAt;
  final DateTime? lastResumedAt;
  final DateTime? completedAt;
  final int elapsedSeconds; // accumulated time (pause-aware)
  final String status; // 'active', 'paused', 'completed'

  WorkoutSession({
    required this.id,
    required this.planId,
    required this.workoutId,
    required this.workoutName,
    required this.caloriesBurn,
    required this.startedAt,
    this.lastResumedAt,
    this.completedAt,
    this.elapsedSeconds = 0,
    this.status = 'active',
  });

  bool get isActive => status == 'active';
  bool get isPaused => status == 'paused';
  bool get isCompleted => status == 'completed';
  bool get isSkipped => status == 'skipped';
  int get durationMinutes => elapsedSeconds ~/ 60;
  int? get durationSeconds => isCompleted ? elapsedSeconds : null;

  Map<String, dynamic> toMap() {
    return {
      'planId': planId,
      'workoutId': workoutId,
      'workoutName': workoutName,
      'caloriesBurn': caloriesBurn,
      'startedAt': Timestamp.fromDate(startedAt),
      'lastResumedAt':
          lastResumedAt != null ? Timestamp.fromDate(lastResumedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'elapsedSeconds': elapsedSeconds,
      'status': status,
    };
  }

  factory WorkoutSession.fromMap(String id, Map<String, dynamic> map) {
    return WorkoutSession(
      id: id,
      planId: map['planId'] as String,
      workoutId: map['workoutId'] as String,
      workoutName: map['workoutName'] as String,
      caloriesBurn: map['caloriesBurn'] as int? ?? 0,
      startedAt: (map['startedAt'] as Timestamp).toDate(),
      lastResumedAt: map['lastResumedAt'] != null
          ? (map['lastResumedAt'] as Timestamp).toDate()
          : null,
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
      elapsedSeconds: map['elapsedSeconds'] as int? ??
          map['durationSeconds'] as int? ??
          0,
      status: map['status'] as String? ??
          (map['isCompleted'] == true ? 'completed' : 'active'),
    );
  }
}
