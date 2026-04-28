import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';
import '../utils/pst_time.dart';
import 'auth_service.dart';
import 'workout_service.dart';

class ChatService extends ChangeNotifier {
  static const String _baseUrl = 'https://api.openai.com/v1/chat/completions';

  static String get _apiKey => dotenv.env['OPENAI_API_KEY'] ?? '';

  final List<ChatMessage> _messages = [];
  final List<Map<String, String>> _conversationHistory = [];
  bool _isLoading = false;
  String _streamingContent = '';

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String get streamingContent => _streamingContent;

  static const String _systemPrompt = '''
You are an iFitness AI workout assistant. You help users with fitness, workout plans, nutrition, exercise form, recovery, and health-related questions.

RULES:
- Answer ANY question related to fitness, workouts, exercise, nutrition, health, wellness, recovery, stretching, form, motivation, or general workout advice — even if the user does not have an active workout plan.
- You can give general fitness advice, recommend exercises, explain proper form, suggest routines, discuss nutrition, and answer health/wellness questions.
- If the user asks something completely off-topic (politics, coding, math, etc.), politely refuse and redirect them to fitness topics.
- Be encouraging, supportive, and knowledgeable.
- Keep responses concise but helpful.
- Use the current date and day of the week provided in the context to answer time-related questions accurately.
- When the user asks about exercises or workouts, FIRST reference the exercises already in their current plan (if they have one) before suggesting additional ones. This helps the user see how your advice connects to what they are already doing.

WORKOUT PLAN MODIFICATION:
When the user asks to modify their workout plan (add a workout, remove a workout, swap a workout, change difficulty, etc.), you MUST respond with:
1. A brief text explanation of what you're doing
2. A JSON action block wrapped in <<<ACTION>>> and <<<END_ACTION>>> tags

Supported actions:

To ADD a workout to a specific day:
<<<ACTION>>>
{
  "action": "add_workout",
  "workout": {
    "name": "Workout Name",
    "description": "Brief description",
    "dayOfWeek": "Monday",
    "durationMinutes": 30,
    "difficulty": "Beginner|Intermediate|Advanced",
    "category": "Strength|Cardio|Core|Flexibility|HIIT|Full Body",
    "imageIcon": "emoji",
    "caloriesBurn": 250,
    "exercises": [
      {"name": "Exercise Name", "sets": 3, "reps": 12, "durationSeconds": null, "equipment": null}
    ]
  }
}
<<<END_ACTION>>>

To REMOVE a workout on a specific day:
<<<ACTION>>>
{"action": "remove_workout", "day": "Monday"}
<<<END_ACTION>>>

To REPLACE a workout on a specific day with a new one:
<<<ACTION>>>
{
  "action": "replace_workout",
  "day": "Monday",
  "workout": { ...same workout JSON structure as add_workout... }
}
<<<END_ACTION>>>

To REPLACE THE ENTIRE PLAN (e.g., "make all workouts harder", "change my whole plan"):
<<<ACTION>>>
{
  "action": "replace_all_workouts",
  "workouts": [ ...array of workout objects with same structure as add_workout... ]
}
<<<END_ACTION>>>

To MODIFY EXERCISES within a workout on a specific day (e.g., "remove calf raises from Tuesday", "add push-ups to Monday", "swap squats for lunges on Wednesday"):
<<<ACTION>>>
{
  "action": "modify_exercises",
  "day": "Tuesday",
  "exercises": [
    {"name": "Exercise Name", "sets": 3, "reps": 12, "durationSeconds": null, "equipment": null}
  ]
}
<<<END_ACTION>>>
For modify_exercises, provide the COMPLETE updated exercise list for that day's workout. Keep all existing exercises that should stay, remove the ones the user wants removed, and add any new ones.

For imageIcon use: \u{1F3CB}\u{FE0F} (strength), \u{1F525} (HIIT/cardio), \u{1F4AA} (upper body), \u{1F9B5} (legs), \u{1F9D8} (flexibility/yoga), \u{1F3C3} (running/cardio), \u{1F3AF} (core)
For dayOfWeek use exactly one of: Sunday, Monday, Tuesday, Wednesday, Thursday, Friday, Saturday

IMPORTANT:
- Always check the user's current plan context before making changes.
- Never schedule two workouts on the same day unless replacing.
- If removing a workout, only remove if it exists on that day.
- When the user asks to change individual exercises within a workout, use modify_exercises — do NOT use remove_workout.
- Only use remove_workout when the user wants to remove an entire workout day from the plan.
- When the user has no active plan, tell them to generate one first from the Workout Plan screen.
''';

  /// Adds a non-user message directly (used for welcome message).
  void addMessage(String content, {bool isUser = false}) {
    final message = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      isUser: isUser,
      timestamp: DateTime.now(),
    );
    _messages.add(message);
    notifyListeners();
  }

  /// Sends a user message and gets an AI response.
  /// [workoutService] is passed from the screen to access/modify the active plan.
  /// [authService] is passed so the assistant can reference the user's stats
  /// (workouts completed, streak, calories) in its responses.
  Future<void> sendMessage(
    String content, {
    WorkoutService? workoutService,
    AuthService? authService,
  }) async {
    // Add user message
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      isUser: true,
      timestamp: DateTime.now(),
    );
    _messages.add(userMessage);
    _conversationHistory.add({'role': 'user', 'content': content});

    _isLoading = true;
    notifyListeners();

    try {
      if (_apiKey.isEmpty || _apiKey == 'your-api-key-here') {
        throw Exception('OpenAI API key not configured. Add your key to .env');
      }

      // Build plan + stats context
      final planContext = await _buildPlanContext(workoutService, authService);

      // Build messages for API call
      final apiMessages = <Map<String, String>>[
        {'role': 'system', 'content': _systemPrompt},
        if (planContext.isNotEmpty)
          {'role': 'system', 'content': planContext},
        ..._conversationHistory,
      ];

      // Use streaming API
      final request = http.Request('POST', Uri.parse(_baseUrl));
      request.headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      });
      request.body = jsonEncode({
        'model': 'gpt-4o-mini',
        'messages': apiMessages,
        'temperature': 0.7,
        'max_tokens': 2000,
        'stream': true,
      });

      final client = http.Client();
      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode != 200) {
        final body = await streamedResponse.stream.bytesToString();
        client.close();
        final error = jsonDecode(body);
        throw Exception(
          error['error']?['message'] ?? 'API error (${streamedResponse.statusCode})',
        );
      }

      _streamingContent = '';
      final buffer = StringBuffer();
      String sseBuffer = '';

      await for (final chunk in streamedResponse.stream.transform(utf8.decoder)) {
        sseBuffer += chunk;
        final lines = sseBuffer.split('\n');
        // Keep the last potentially incomplete line in the buffer
        sseBuffer = lines.removeLast();

        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.isEmpty || !trimmed.startsWith('data: ')) continue;
          final data = trimmed.substring(6);
          if (data == '[DONE]') continue;

          try {
            final json = jsonDecode(data) as Map<String, dynamic>;
            final delta = json['choices']?[0]?['delta']?['content'] as String?;
            if (delta != null) {
              buffer.write(delta);
              _streamingContent = buffer.toString();
              notifyListeners();
            }
          } catch (_) {
            // Skip malformed SSE chunks
          }
        }
      }

      client.close();
      final aiContent = buffer.toString();

      // Check for action blocks and execute them
      String displayText = aiContent;
      if (aiContent.contains('<<<ACTION>>>') && aiContent.contains('<<<END_ACTION>>>')) {
        displayText = await _handleActionResponse(aiContent, workoutService);
      }

      // Clean up display text
      displayText = displayText.trim();

      _conversationHistory.add({'role': 'assistant', 'content': aiContent});

      final aiMessage = ChatMessage(
        id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
        content: displayText,
        isUser: false,
        timestamp: DateTime.now(),
      );
      _messages.add(aiMessage);
    } catch (e) {
      final errorMessage = ChatMessage(
        id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
        content: 'Sorry, I encountered an error: ${e.toString().replaceFirst('Exception: ', '')}. Please try again.',
        isUser: false,
        timestamp: DateTime.now(),
      );
      _messages.add(errorMessage);
    }

    _streamingContent = '';
    _isLoading = false;
    notifyListeners();
  }

  /// Builds a context string describing the user's current active workout plan.
  Future<String> _buildPlanContext(
    WorkoutService? workoutService,
    AuthService? authService,
  ) async {
    final now = PstTime.now();
    final todayName = PstTime.todayName();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final timeContext = 'Today is $todayName, $dateStr.';

    // User progress stats — included whenever the user is logged in, even if
    // they don't have a plan yet. Weekly calories are fetched live since the
    // value isn't stored on the user document.
    final user = authService?.currentUser;
    String statsContext = '';
    if (user != null) {
      int weeklyCalories = 0;
      if (workoutService != null) {
        try {
          weeklyCalories = await workoutService.getWeekCaloriesBurned();
        } catch (_) {
          // Non-fatal: omit weekly calories if the query fails.
        }
      }
      statsContext = '''
User progress stats:
- Total workouts completed (all-time): ${user.workoutsCompleted}
- Current workout streak: ${user.streakDays} (consecutive scheduled workouts completed without missing one)
- Calories burned this week: $weeklyCalories
- Calories burned all-time: ${user.caloriesBurned}
- Fitness level: ${user.fitnessLevel ?? 'not set'}''';
    }

    if (workoutService == null) {
      return statsContext.isEmpty ? timeContext : '$timeContext\n\n$statsContext';
    }

    final plan = workoutService.activePlan;
    if (plan == null) {
      final base = '$timeContext\nThe user does not currently have an active workout plan.';
      return statsContext.isEmpty ? base : '$base\n\n$statsContext';
    }

    final workoutsJson = plan.workouts.map((w) => {
      'dayOfWeek': w.dayOfWeek,
      'name': w.name,
      'description': w.description,
      'difficulty': w.difficulty,
      'category': w.category,
      'durationMinutes': w.durationMinutes,
      'caloriesBurn': w.caloriesBurn,
      'exercises': w.exercises.map((e) => {
        'name': e.name,
        'sets': e.sets,
        'reps': e.reps,
        'durationSeconds': e.durationSeconds,
        'equipment': e.equipment,
      }).toList(),
    }).toList();

    // Find today's workout
    final todaysWorkout = plan.workouts
        .where((w) => w.dayOfWeek == todayName)
        .toList();
    final todayInfo = todaysWorkout.isNotEmpty
        ? 'Today\'s workout ($todayName): ${todaysWorkout.first.name}'
        : 'Today ($todayName) is a rest day, no workout scheduled.';

    final planSection = '''The user's current active workout plan:
- Plan name: ${plan.name}
- Fitness level: ${plan.fitnessLevel}
- Equipment: ${plan.equipment.join(', ')}
- Workouts: ${jsonEncode(workoutsJson)}''';

    final sections = <String>[
      '$timeContext\n$todayInfo',
      if (statsContext.isNotEmpty) statsContext,
      planSection,
    ];
    return sections.join('\n\n');
  }

  /// Parses action blocks from the AI response, executes them, and returns the display text.
  Future<String> _handleActionResponse(String aiContent, WorkoutService? workoutService) async {
    final actionStart = aiContent.indexOf('<<<ACTION>>>');
    final actionEnd = aiContent.indexOf('<<<END_ACTION>>>');

    final textBefore = aiContent.substring(0, actionStart).trim();
    final textAfter = aiContent.substring(actionEnd + '<<<END_ACTION>>>'.length).trim();
    final actionJson = aiContent.substring(actionStart + '<<<ACTION>>>'.length, actionEnd).trim();

    String resultNote = '';

    try {
      final action = jsonDecode(actionJson) as Map<String, dynamic>;
      await _executeAction(action, workoutService);
      resultNote = '\n\nYour workout plan has been updated!';
    } catch (e) {
      debugPrint('Failed to execute plan action: $e');
      resultNote = '\n\nI tried to update your plan but encountered an error. Please try again.';
    }

    final displayParts = [
      if (textBefore.isNotEmpty) textBefore,
      if (textAfter.isNotEmpty) textAfter,
    ];

    return (displayParts.isNotEmpty ? displayParts.join('\n\n') : 'Done!') + resultNote;
  }

  /// Executes a workout plan modification action against Firestore via WorkoutService.
  Future<void> _executeAction(Map<String, dynamic> action, WorkoutService? workoutService) async {
    if (workoutService == null) {
      throw Exception('Workout service not available');
    }

    final plan = workoutService.activePlan;
    if (plan == null) {
      throw Exception('No active workout plan to modify');
    }

    final actionType = action['action'] as String;
    List<Workout> updatedWorkouts = List.from(plan.workouts);

    switch (actionType) {
      case 'add_workout':
        final workoutData = action['workout'] as Map<String, dynamic>;
        final newWorkout = _parseWorkoutFromAction(workoutData, updatedWorkouts.length);
        final day = newWorkout.dayOfWeek;
        final existing = updatedWorkouts.where((w) => w.dayOfWeek == day).toList();
        if (existing.isNotEmpty) {
          throw Exception('There is already a workout on $day. Use replace_workout instead.');
        }
        updatedWorkouts.add(newWorkout);
        break;

      case 'remove_workout':
        final day = action['day'] as String;
        final before = updatedWorkouts.length;
        updatedWorkouts.removeWhere((w) => w.dayOfWeek == day);
        if (updatedWorkouts.length == before) {
          throw Exception('No workout found on $day to remove.');
        }
        break;

      case 'replace_workout':
        final day = action['day'] as String;
        final workoutData = action['workout'] as Map<String, dynamic>;
        final newWorkout = _parseWorkoutFromAction(workoutData, updatedWorkouts.length);
        updatedWorkouts.removeWhere((w) => w.dayOfWeek == day);
        updatedWorkouts.add(newWorkout);
        break;

      case 'modify_exercises':
        final day = action['day'] as String;
        final exercisesList = action['exercises'] as List<dynamic>;
        final existingIndex = updatedWorkouts.indexWhere((w) => w.dayOfWeek == day);
        if (existingIndex == -1) {
          throw Exception('No workout found on $day to modify.');
        }
        final existing = updatedWorkouts[existingIndex];
        final newExercises = exercisesList.map((e) {
          final ex = e as Map<String, dynamic>;
          return Exercise(
            name: ex['name'] as String,
            sets: ex['sets'] as int,
            reps: (ex['reps'] as int?) ?? 1,
            durationSeconds: ex['durationSeconds'] as int?,
            equipment: ex['equipment'] as String?,
          );
        }).toList();
        updatedWorkouts[existingIndex] = Workout(
          id: existing.id,
          name: existing.name,
          description: existing.description,
          durationMinutes: existing.durationMinutes,
          difficulty: existing.difficulty,
          category: existing.category,
          imageIcon: existing.imageIcon,
          caloriesBurn: existing.caloriesBurn,
          dayOfWeek: existing.dayOfWeek,
          exercises: newExercises,
        );
        break;

      case 'replace_all_workouts':
        final workoutsList = action['workouts'] as List<dynamic>;
        updatedWorkouts = workoutsList.asMap().entries.map((entry) {
          return _parseWorkoutFromAction(
            entry.value as Map<String, dynamic>,
            entry.key,
          );
        }).toList();
        break;

      default:
        throw Exception('Unknown action: $actionType');
    }

    // Save the updated plan
    final updatedPlan = plan.copyWith(workouts: updatedWorkouts);
    await workoutService.savePlan(updatedPlan);
  }

  /// Parses a Workout object from an action JSON block.
  Workout _parseWorkoutFromAction(Map<String, dynamic> w, int index) {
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
      id: 'ai_chat_${DateTime.now().millisecondsSinceEpoch}_$index',
      name: w['name'] as String,
      description: w['description'] as String? ?? '',
      durationMinutes: w['durationMinutes'] as int? ?? 30,
      difficulty: w['difficulty'] as String? ?? 'Intermediate',
      category: w['category'] as String? ?? 'Strength',
      imageIcon: w['imageIcon'] as String? ?? '🏋️',
      caloriesBurn: w['caloriesBurn'] as int? ?? 200,
      dayOfWeek: w['dayOfWeek'] as String?,
      exercises: exercises,
    );
  }

  void clearMessages() {
    _messages.clear();
    _conversationHistory.clear();
    notifyListeners();
  }
}
