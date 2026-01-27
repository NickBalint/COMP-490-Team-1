import '../models/models.dart';

class WorkoutService {
  // Mock workout data
  static List<Workout> getRecommendedWorkouts() {
    return [
      Workout(
        id: '1',
        name: 'Full Body Burn',
        description: 'A comprehensive workout targeting all major muscle groups',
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
        id: '2',
        name: 'HIIT Cardio Blast',
        description: 'High-intensity interval training to maximize calorie burn',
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
        id: '3',
        name: 'Core Crusher',
        description: 'Strengthen and define your core muscles',
        durationMinutes: 25,
        difficulty: 'Beginner',
        category: 'Core',
        imageIcon: '💪',
        caloriesBurn: 200,
        exercises: [
          Exercise(name: 'Crunches', sets: 3, reps: 20),
          Exercise(name: 'Russian Twists', sets: 3, reps: 15),
          Exercise(name: 'Leg Raises', sets: 3, reps: 12),
          Exercise(name: 'Bicycle Crunches', sets: 3, reps: 20),
        ],
      ),
      Workout(
        id: '4',
        name: 'Upper Body Power',
        description: 'Build strength in your arms, chest, and back',
        durationMinutes: 40,
        difficulty: 'Intermediate',
        category: 'Strength',
        imageIcon: '💪',
        caloriesBurn: 300,
        exercises: [
          Exercise(name: 'Dumbbell Press', sets: 4, reps: 10, equipment: 'Dumbbells'),
          Exercise(name: 'Bent Over Rows', sets: 4, reps: 12, equipment: 'Dumbbells'),
          Exercise(name: 'Tricep Dips', sets: 3, reps: 15),
          Exercise(name: 'Bicep Curls', sets: 3, reps: 12, equipment: 'Dumbbells'),
        ],
      ),
      Workout(
        id: '5',
        name: 'Yoga Flow',
        description: 'Improve flexibility and mindfulness',
        durationMinutes: 35,
        difficulty: 'Beginner',
        category: 'Flexibility',
        imageIcon: '🧘',
        caloriesBurn: 150,
        exercises: [
          Exercise(name: 'Sun Salutation', sets: 5, reps: 1),
          Exercise(name: 'Warrior Pose', sets: 2, reps: 1, durationSeconds: 60),
          Exercise(name: 'Downward Dog', sets: 3, reps: 1, durationSeconds: 45),
          Exercise(name: 'Child\'s Pose', sets: 2, reps: 1, durationSeconds: 60),
        ],
      ),
    ];
  }

  // Generate personalized workout plan based on setup
  static List<Workout> generateWorkoutPlan(String fitnessLevel, List<String> equipment) {
    List<Workout> allWorkouts = getRecommendedWorkouts();
    
    // Filter based on fitness level
    List<Workout> filtered = allWorkouts.where((workout) {
      if (fitnessLevel == 'Beginner') {
        return workout.difficulty == 'Beginner' || workout.difficulty == 'Intermediate';
      } else if (fitnessLevel == 'Intermediate') {
        return true;
      } else {
        return workout.difficulty == 'Intermediate' || workout.difficulty == 'Advanced';
      }
    }).toList();

    // If equipment includes dumbbells, prioritize strength workouts
    if (equipment.contains('Dumbbells')) {
      filtered.sort((a, b) {
        if (a.category == 'Strength' && b.category != 'Strength') return -1;
        if (a.category != 'Strength' && b.category == 'Strength') return 1;
        return 0;
      });
    }

    return filtered;
  }

  // Get upcoming scheduled workouts (mock)
  static List<Map<String, dynamic>> getUpcomingWorkouts() {
    return [
      {
        'workout': getRecommendedWorkouts()[0],
        'scheduledDate': DateTime.now().add(const Duration(hours: 2)),
        'isToday': true,
      },
      {
        'workout': getRecommendedWorkouts()[2],
        'scheduledDate': DateTime.now().add(const Duration(days: 1)),
        'isToday': false,
      },
      {
        'workout': getRecommendedWorkouts()[4],
        'scheduledDate': DateTime.now().add(const Duration(days: 2)),
        'isToday': false,
      },
    ];
  }
}
