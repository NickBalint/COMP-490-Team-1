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
  });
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
}
