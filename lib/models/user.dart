class User {
  final String username;
  final String password;
  String? fitnessLevel;
  List<String>? equipment;
  bool hasCompletedSetup;
  int workoutsCompleted;
  int streakDays;
  int caloriesBurned;

  User({
    required this.username,
    required this.password,
    this.fitnessLevel,
    this.equipment,
    this.hasCompletedSetup = false,
    this.workoutsCompleted = 0,
    this.streakDays = 0,
    this.caloriesBurned = 0,
  });

  User copyWith({
    String? username,
    String? password,
    String? fitnessLevel,
    List<String>? equipment,
    bool? hasCompletedSetup,
    int? workoutsCompleted,
    int? streakDays,
    int? caloriesBurned,
  }) {
    return User(
      username: username ?? this.username,
      password: password ?? this.password,
      fitnessLevel: fitnessLevel ?? this.fitnessLevel,
      equipment: equipment ?? this.equipment,
      hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
      workoutsCompleted: workoutsCompleted ?? this.workoutsCompleted,
      streakDays: streakDays ?? this.streakDays,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
    );
  }
}
