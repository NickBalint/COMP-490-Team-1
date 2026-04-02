import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';
import '../utils/pst_time.dart';

class AIWorkoutService {
  static const String _baseUrl = 'https://api.openai.com/v1/chat/completions';

  static String get _apiKey => dotenv.env['OPENAI_API_KEY'] ?? '';

  static const String _systemPrompt = '''
You are a certified personal trainer and fitness coach. Your job is to create personalized weekly workout plans assigned to specific days.

RULES:
- Only use exercises that match the user's available equipment
- "No Equipment" means bodyweight-only exercises
- The week runs Sunday through Saturday. Assign each workout to a specific day within this range.
- The user will tell you what day of the week today is. You MUST assign a workout to that day — it should never be a rest day on the user's signup day.
- Leave rest days with no workout — do NOT include entries for rest days
- You MUST follow the exact number of workouts per week based on fitness level:
  - Beginner: exactly 3 or 4 workouts/week, lower sets/reps, longer rest, simpler movements
  - Intermediate: exactly 4 or 5 workouts/week, moderate sets/reps, compound movements
  - Advanced: exactly 5 or 6 workouts/week, higher volume, supersets, advanced movements
- IMPORTANT: For Advanced level, you must generate at least 5 workouts. Never generate fewer than 5 for Advanced.
- Each workout should target different muscle groups or training styles for balanced programming
- Space out muscle groups — never work the same muscles on consecutive days
- Include warm-up friendly exercises early in each workout
- Provide realistic calorie burn estimates
- Each workout should have 4-6 exercises

You MUST respond with valid JSON only, no markdown, no explanation. Use this exact structure:

{
  "workouts": [
    {
      "name": "Workout Name",
      "description": "Brief description of the workout focus",
      "dayOfWeek": "Monday",
      "durationMinutes": 30,
      "difficulty": "Beginner|Intermediate|Advanced",
      "category": "Strength|Cardio|Core|Flexibility|HIIT|Full Body",
      "imageIcon": "emoji",
      "caloriesBurn": 250,
      "exercises": [
        {
          "name": "Exercise Name",
          "sets": 3,
          "reps": 12,
          "durationSeconds": null,
          "equipment": null
        }
      ]
    }
  ]
}

For dayOfWeek use exactly one of: Sunday, Monday, Tuesday, Wednesday, Thursday, Friday, Saturday

For imageIcon use one of: 🏋️ (strength), 🔥 (HIIT/cardio), 💪 (upper body), 🦵 (legs), 🧘 (flexibility/yoga), 🏃 (running/cardio), 🎯 (core)

For exercises:
- Use "reps" for rep-based exercises (set durationSeconds to null)
- Use "durationSeconds" for timed exercises like planks (set reps to 1)
- Set "equipment" to the equipment name if needed, or null for bodyweight
''';

  /// Calls OpenAI to generate a personalized workout plan.
  static Future<List<Workout>> generateWorkoutPlan({
    required String fitnessLevel,
    required List<String> equipment,
  }) async {
    if (_apiKey.isEmpty || _apiKey == 'your-api-key-here') {
      throw Exception('OpenAI API key not configured. Add your key to .env');
    }

    final userPrompt = _buildUserPrompt(fitnessLevel, equipment);

    final response = await http.post(
      Uri.parse(_baseUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-4o-mini',
        'messages': [
          {'role': 'system', 'content': _systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        'response_format': {'type': 'json_object'},
        'temperature': 0.7,
        'max_tokens': 4000,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(
        error['error']?['message'] ??
            'OpenAI API error (${response.statusCode})',
      );
    }

    final data = jsonDecode(response.body);
    final content = data['choices'][0]['message']['content'] as String;

    return _parseWorkouts(content);
  }

  static String _buildUserPrompt(
      String fitnessLevel, List<String> equipment) {
    final equipmentStr = equipment.join(', ');
    final todayName = PstTime.todayName();

    return '''
Create a personalized weekly workout plan for me.

Fitness Level: $fitnessLevel
Available Equipment: $equipmentStr
Today is: $todayName

IMPORTANT: You MUST include a workout for $todayName — today cannot be a rest day. Assign workouts to days across the full week (Sunday through Saturday). Follow the exact workout count for my level (Beginner: 3-4, Intermediate: 4-5, Advanced: 5-6). Today must have a workout. Make sure the workouts are varied, cover different muscle groups, and use my available equipment effectively.
''';
  }

  static List<Workout> _parseWorkouts(String content) {
    // Clean up response — strip markdown code fences if present
    String cleaned = content.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceFirst(RegExp(r'^```json?\s*'), '');
      cleaned = cleaned.replaceFirst(RegExp(r'```\s*$'), '');
    }

    final json = jsonDecode(cleaned) as Map<String, dynamic>;
    final workoutsList = json['workouts'] as List<dynamic>;

    return workoutsList.asMap().entries.map((entry) {
      final index = entry.key;
      final w = entry.value as Map<String, dynamic>;

      final exercises = (w['exercises'] as List<dynamic>).map((e) {
        final ex = e as Map<String, dynamic>;
        return Exercise(
          name: ex['name'] as String,
          sets: ex['sets'] as int,
          reps: (ex['reps'] as int?) ?? 1,
          durationSeconds: ex['durationSeconds'] as int?,
          equipment: ex['equipment'] as String?,
        );
      }).toList();

      return Workout(
        id: 'ai_${DateTime.now().millisecondsSinceEpoch}_${index + 1}',
        name: w['name'] as String,
        description: w['description'] as String,
        durationMinutes: w['durationMinutes'] as int,
        difficulty: w['difficulty'] as String,
        category: w['category'] as String,
        imageIcon: w['imageIcon'] as String? ?? '🏋️',
        caloriesBurn: w['caloriesBurn'] as int,
        dayOfWeek: w['dayOfWeek'] as String?,
        exercises: exercises,
      );
    }).toList();
  }
}
