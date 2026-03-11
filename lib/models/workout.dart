class Workout {
  final String id;
  final String name;
  final String description;
  final int durationMinutes;
  final String difficulty;
  final String category;
  final List<Exercise> exercises;
  final String imageIcon;
  final int caloriesBurn;
  final String? dayOfWeek; // "Monday", "Tuesday", etc.

  Workout({
    required this.id,
    required this.name,
    required this.description,
    required this.durationMinutes,
    required this.difficulty,
    required this.category,
    required this.exercises,
    required this.imageIcon,
    required this.caloriesBurn,
    this.dayOfWeek,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'durationMinutes': durationMinutes,
      'difficulty': difficulty,
      'category': category,
      'imageIcon': imageIcon,
      'caloriesBurn': caloriesBurn,
      'dayOfWeek': dayOfWeek,
      'exercises': exercises.map((e) => e.toMap()).toList(),
    };
  }

  factory Workout.fromMap(Map<String, dynamic> map) {
    return Workout(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      durationMinutes: map['durationMinutes'] as int,
      difficulty: map['difficulty'] as String,
      category: map['category'] as String,
      imageIcon: map['imageIcon'] as String? ?? '🏋️',
      caloriesBurn: map['caloriesBurn'] as int,
      dayOfWeek: map['dayOfWeek'] as String?,
      exercises: (map['exercises'] as List<dynamic>)
          .map((e) => Exercise.fromMap(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class Exercise {
  final String name;
  final int sets;
  final int reps;
  final int? durationSeconds;
  final String? equipment;

  Exercise({
    required this.name,
    required this.sets,
    required this.reps,
    this.durationSeconds,
    this.equipment,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'sets': sets,
      'reps': reps,
      'durationSeconds': durationSeconds,
      'equipment': equipment,
    };
  }

  factory Exercise.fromMap(Map<String, dynamic> map) {
    return Exercise(
      name: map['name'] as String,
      sets: map['sets'] as int,
      reps: (map['reps'] as int?) ?? 1,
      durationSeconds: map['durationSeconds'] as int?,
      equipment: map['equipment'] as String?,
    );
  }
}
