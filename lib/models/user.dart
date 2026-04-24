class User {
  final String uid;
  final String email;
  String? fitnessLevel;
  List<String>? equipment;
  bool hasCompletedSetup;
  int workoutsCompleted;
  int streakDays;
  int caloriesBurned;
  String? photoUrl;

  User({
    required this.uid,
    required this.email,
    this.fitnessLevel,
    this.equipment,
    this.hasCompletedSetup = false,
    this.workoutsCompleted = 0,
    this.streakDays = 0,
    this.caloriesBurned = 0,
    this.photoUrl,
  });

  User copyWith({
    String? uid,
    String? email,
    String? fitnessLevel,
    List<String>? equipment,
    bool? hasCompletedSetup,
    int? workoutsCompleted,
    int? streakDays,
    int? caloriesBurned,
    String? photoUrl,
  }) {
    return User(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fitnessLevel: fitnessLevel ?? this.fitnessLevel,
      equipment: equipment ?? this.equipment,
      hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
      workoutsCompleted: workoutsCompleted ?? this.workoutsCompleted,
      streakDays: streakDays ?? this.streakDays,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }

  /// Convert User to a Map for Firestore storage.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'fitnessLevel': fitnessLevel,
      'equipment': equipment,
      'hasCompletedSetup': hasCompletedSetup,
      'workoutsCompleted': workoutsCompleted,
      'streakDays': streakDays,
      'caloriesBurned': caloriesBurned,
      'photoUrl': photoUrl,
    };
  }

  /// Create a User from a Firestore document map.
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      fitnessLevel: map['fitnessLevel'],
      equipment: map['equipment'] != null
          ? List<String>.from(map['equipment'])
          : null,
      hasCompletedSetup: map['hasCompletedSetup'] ?? false,
      workoutsCompleted: map['workoutsCompleted'] ?? 0,
      streakDays: map['streakDays'] ?? 0,
      caloriesBurned: map['caloriesBurned'] ?? 0,
      photoUrl: map['photoUrl'],
    );
  }
}
