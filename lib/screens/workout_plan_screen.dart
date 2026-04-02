import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/ai_workout_service.dart';
import '../services/workout_service.dart';
import '../theme/app_theme.dart';
import 'main_navigation.dart';

class WorkoutPlanScreen extends StatefulWidget {
  final String fitnessLevel;
  final List<String> equipment;

  const WorkoutPlanScreen({
    super.key,
    required this.fitnessLevel,
    required this.equipment,
  });

  @override
  State<WorkoutPlanScreen> createState() => _WorkoutPlanScreenState();
}

class _WorkoutPlanScreenState extends State<WorkoutPlanScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  String _source = 'ai';
  List<Workout> _workouts = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _generatePlan();
  }

  Future<void> _generatePlan() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final workouts = await AIWorkoutService.generateWorkoutPlan(
        fitnessLevel: widget.fitnessLevel,
        equipment: widget.equipment,
      );
      if (!mounted) return;
      setState(() {
        _workouts = workouts;
        _source = 'ai';
        _isLoading = false;
      });
      _animationController.forward();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _workouts = WorkoutService.getFallbackWorkouts(
          widget.fitnessLevel,
          widget.equipment,
        );
        _source = 'fallback';
        _error = e.toString();
        _isLoading = false;
      });
      _animationController.forward();
    }
  }

  Future<void> _savePlanAndContinue() async {
    setState(() => _isSaving = true);

    final plan = WorkoutPlan(
      id: '',
      name: 'AI Workout Plan',
      createdAt: DateTime.now(),
      fitnessLevel: widget.fitnessLevel,
      equipment: widget.equipment,
      isActive: true,
      source: _source,
      workouts: _workouts,
    );

    try {
      await context.read<WorkoutService>().savePlan(plan);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save plan: $e'),
          backgroundColor: AppTheme.accentColor,
        ),
      );
      setState(() => _isSaving = false);
      return;
    }

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainNavigation()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading ? _buildLoadingState() : _buildPlanContent(),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: AppTheme.gradientCardDecoration,
            child: const Icon(
              Icons.auto_awesome,
              size: 60,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Creating Your Plan',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Our AI is analyzing your profile and\ncrafting a personalized workout plan...',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.fitnessLevel} • ${widget.equipment.join(", ")}',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.primaryColor.withAlpha(180),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanContent() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Error banner if AI failed
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: Colors.orange.shade700, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'AI generation unavailable — showing a starter plan instead.',
                              style: TextStyle(
                                color: Colors.orange.shade800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _animationController.reset();
                              _generatePlan();
                            },
                            child: const Text('Retry',
                                style: TextStyle(fontSize: 13)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Success header
                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: AppTheme.accentGradient,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Icon(
                        _error != null ? Icons.fitness_center : Icons.check,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      _error != null
                          ? 'Your Starter Plan'
                          : 'Your Plan is Ready!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      _error != null
                          ? 'Based on your ${widget.fitnessLevel.toLowerCase()} fitness level'
                          : 'AI-personalized for your ${widget.fitnessLevel.toLowerCase()} level',
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Weekly plan summary
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.cardDecorationOf(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                color: AppTheme.primaryColor),
                            const SizedBox(width: 12),
                            Text(
                              'Weekly Plan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatItem(
                                '${_workouts.length}', 'Workouts'),
                            _buildStatItem(
                              '${_workouts.fold(0, (sum, w) => sum + w.durationMinutes)}',
                              'Minutes',
                            ),
                            _buildStatItem(
                              '${_workouts.fold(0, (sum, w) => sum + w.caloriesBurn)}',
                              'Calories',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Your Workouts',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Workout list
                  ..._workouts.map((workout) {
                    return _buildWorkoutCard(workout);
                  }),
                ],
              ),
            ),
          ),
          // Save & Continue button
          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _savePlanAndContinue,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Start Your Journey'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkoutCard(Workout workout) {
    final dayLabel = workout.dayOfWeek ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecorationOf(context),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                workout.imageIcon,
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  workout.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 14, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                    const SizedBox(width: 4),
                    Text(
                      '${workout.durationMinutes} min',
                      style:
                          TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.local_fire_department,
                        size: 14, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                    const SizedBox(width: 4),
                    Text(
                      '${workout.caloriesBurn} cal',
                      style:
                          TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _getDifficultyColor(workout.difficulty).withAlpha(25),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              workout.difficulty,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _getDifficultyColor(workout.difficulty),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'Beginner':
        return AppTheme.secondaryColor;
      case 'Intermediate':
        return AppTheme.primaryColor;
      case 'Advanced':
        return AppTheme.accentColor;
      default:
        return AppTheme.textSecondary;
    }
  }
}
