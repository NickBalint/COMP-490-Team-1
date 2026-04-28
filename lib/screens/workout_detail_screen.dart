import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/workout_service.dart';
import '../theme/app_theme.dart';
import '../theme/equipment_icons.dart';
import '../utils/pst_time.dart';

enum _StartOverChoice { countBoth, replace }

class WorkoutDetailScreen extends StatefulWidget {
  final Workout workout;

  const WorkoutDetailScreen({super.key, required this.workout});

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  Timer? _timer;
  int _displaySeconds = 0;
  List<WorkoutSession> _history = [];
  bool _loadingHistory = true;
  WorkoutSession? _todayCompleted;
  bool _skippedToday = false;
  bool _justCompleted = false; // true immediately after completing
  int _completedSeconds = 0; // final time when just completed

  @override
  void initState() {
    super.initState();
    _syncWithActiveSession();
    _loadHistory();
  }

  void _syncWithActiveSession() {
    final session = context.read<WorkoutService>().activeSession;
    if (session != null && session.workoutId == widget.workout.id) {
      if (session.isActive) {
        final resumedAt = session.lastResumedAt ?? session.startedAt;
        final running = DateTime.now().difference(resumedAt).inSeconds;
        _displaySeconds = session.elapsedSeconds + running;
        _startTimer();
      } else if (session.isPaused) {
        _displaySeconds = session.elapsedSeconds;
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final session = context.read<WorkoutService>().activeSession;
      if (session == null || !session.isActive) {
        _timer?.cancel();
        return;
      }
      final resumedAt = session.lastResumedAt ?? session.startedAt;
      final running = DateTime.now().difference(resumedAt).inSeconds;
      setState(() {
        _displaySeconds = session.elapsedSeconds + running;
      });
    });
  }

  Future<void> _loadHistory() async {
    final workoutService = context.read<WorkoutService>();

    // Load today's status directly (single-field queries, no composite index)
    WorkoutSession? todaySession;
    try {
      todaySession = await workoutService.getTodaySessionForWorkout(widget.workout.id);
    } catch (_) {
      // Today's session lookup failed — non-critical
    }

    // Load history separately — ok if this fails, the today status is what matters
    List<WorkoutSession> sessions;
    try {
      sessions = await workoutService.getSessionsForWorkout(widget.workout.id);
    } catch (_) {
      sessions = [];
    }

    if (!mounted) return;

    setState(() {
      _history = sessions;
      _loadingHistory = false;
      _todayCompleted = todaySession?.isCompleted == true ? todaySession : null;
      _skippedToday = todaySession?.isSkipped == true;
    });

  }

  // ─── Actions ─────────────────────────────────────────────

  Future<void> _startWorkout() async {
    try {
      final workoutService = context.read<WorkoutService>();
      await workoutService.startSession(widget.workout);
      if (!mounted) return;
      _displaySeconds = 0;
      _startTimer();
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start workout: $e'),
          backgroundColor: AppTheme.accentColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _pauseWorkout() async {
    _timer?.cancel();
    try {
      final workoutService = context.read<WorkoutService>();
      await workoutService.pauseSession();
      if (!mounted) return;
      setState(() {
        _displaySeconds =
            workoutService.activeSession?.elapsedSeconds ?? _displaySeconds;
      });
    } catch (e) {
      if (!mounted) return;
      _startTimer(); // restart timer if pause failed
    }
  }

  Future<void> _resumeWorkout() async {
    try {
      final workoutService = context.read<WorkoutService>();
      await workoutService.resumeSession();
      if (!mounted) return;
      _startTimer();
      setState(() {});
    } catch (e) {
      if (!mounted) return;
    }
  }

  Future<void> _completeWorkout() async {
    _timer?.cancel();
    final finalSeconds = _displaySeconds;

    // Set completed state BEFORE the async call so the UI updates immediately
    setState(() {
      _justCompleted = true;
      _completedSeconds = finalSeconds;
    });

    try {
      final workoutService = context.read<WorkoutService>();
      await workoutService.completeSession();

      if (!mounted) return;
      await context.read<AuthService>().refreshUser();

      if (!mounted) return;
      await _loadHistory();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Workout completed! ${_formatDuration(finalSeconds)}'),
          backgroundColor: AppTheme.secondaryColor,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // Revert local completed state so user can retry
      setState(() {
        _justCompleted = false;
        _completedSeconds = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Failed to save completion. Please try again.'),
          backgroundColor: AppTheme.accentColor,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _startOver() async {
    final workoutService = context.read<WorkoutService>();

    // Resolve the session we're about to redo. _todayCompleted is normally
    // set by _loadHistory; right after _justCompleted it may already be set
    // (since _completeWorkout calls _loadHistory before showing the snack),
    // but fall back to a fresh query to be safe.
    WorkoutSession? prevSession = _todayCompleted;
    if (prevSession == null) {
      try {
        prevSession =
            await workoutService.getTodaySessionForWorkout(widget.workout.id);
      } catch (_) {
        prevSession = null;
      }
      if (!mounted) return;
    }

    final choice = await _showStartOverDialog(hasPrevSession: prevSession != null);
    if (choice == null || !mounted) return;

    if (choice == _StartOverChoice.replace && prevSession != null) {
      try {
        await workoutService.cancelCompletedSession(prevSession);
        if (!mounted) return;
        await context.read<AuthService>().refreshUser();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to undo previous completion: $e'),
            backgroundColor: AppTheme.accentColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
        return;
      }
      if (!mounted) return;
    }

    setState(() {
      _justCompleted = false;
      _completedSeconds = 0;
      _todayCompleted = null;
      _displaySeconds = 0;
    });
    await _startWorkout();
  }

  Future<_StartOverChoice?> _showStartOverDialog({required bool hasPrevSession}) {
    return showDialog<_StartOverChoice>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Start Over?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'How should this redo count toward your stats?',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withAlpha(204),
                ),
              ),
              const SizedBox(height: 16),
              _buildChoiceTile(
                dialogContext: dialogContext,
                icon: Icons.add_circle_outline,
                iconColor: AppTheme.secondaryColor,
                title: 'Count both',
                subtitle: 'Extra credit: both completions count',
                value: _StartOverChoice.countBoth,
              ),
              const SizedBox(height: 8),
              _buildChoiceTile(
                dialogContext: dialogContext,
                icon: Icons.history,
                iconColor: AppTheme.primaryColor,
                title: 'Replace previous',
                subtitle: hasPrevSession
                    ? 'I clicked Finish by mistake'
                    : 'No previous completion found to replace',
                value: _StartOverChoice.replace,
                enabled: hasPrevSession,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, null),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildChoiceTile({
    required BuildContext dialogContext,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required _StartOverChoice value,
    bool enabled = true,
  }) {
    final theme = Theme.of(dialogContext);
    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? () => Navigator.pop(dialogContext, value) : null,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.onSurface.withAlpha(40),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withAlpha(170),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _skipWorkout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Skip Workout?'),
        content: const Text(
          'Skipping will reset your streak to 0 and won\'t count towards calories or workouts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentColor),
            child: const Text('Skip'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final workoutService = context.read<WorkoutService>();
    await workoutService.skipWorkout(widget.workout);

    if (!mounted) return;
    await context.read<AuthService>().refreshUser();

    if (!mounted) return;
    setState(() => _skippedToday = true);
    await _loadHistory();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Workout skipped. Streak reset to 0.'),
        backgroundColor: AppTheme.accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _cancelSkip() async {
    final workoutService = context.read<WorkoutService>();
    await workoutService.cancelSkip(widget.workout.id);

    if (!mounted) return;
    setState(() => _skippedToday = false);
    await _loadHistory();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  // ─── Helpers ─────────────────────────────────────────────

  bool get _isScheduledForToday {
    final dayOfWeek = widget.workout.dayOfWeek;
    if (dayOfWeek == null) return true;
    return dayOfWeek == PstTime.todayName();
  }

  WorkoutSession? get _currentSession {
    final session = context.watch<WorkoutService>().activeSession;
    if (session != null && session.workoutId == widget.workout.id) {
      return session;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final workout = widget.workout;
    final session = _currentSession;
    final isThisWorkoutActive = session != null;
    final isRunning = session?.isActive ?? false;
    final isPaused = session?.isPaused ?? false;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(workout.name),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Workout header card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.gradientCardDecoration,
                    child: Column(
                      children: [
                        Text(
                          workout.imageIcon,
                          style: const TextStyle(fontSize: 48),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          workout.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          workout.description,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withAlpha(200),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildHeaderStat(Icons.timer_outlined,
                                '${workout.durationMinutes} min'),
                            _buildHeaderStat(Icons.local_fire_department,
                                '${workout.caloriesBurn} cal'),
                            _buildHeaderStat(Icons.speed, workout.difficulty),
                            if (workout.dayOfWeek != null)
                              _buildHeaderStat(
                                  Icons.calendar_today, workout.dayOfWeek!),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Just completed — show inline completed state with final time
                  if (_justCompleted) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryColor.withAlpha(25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.secondaryColor.withAlpha(75),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppTheme.secondaryColor,
                            size: 36,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Workout Completed',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.secondaryColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatDuration(_completedSeconds),
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]

                  // Active/Paused timer
                  else if (isThisWorkoutActive) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isRunning
                            ? AppTheme.secondaryColor.withAlpha(25)
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isRunning
                              ? AppTheme.secondaryColor.withAlpha(75)
                              : Colors.orange.shade200,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            isRunning
                                ? 'Workout in Progress'
                                : 'Workout Paused',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isRunning
                                  ? AppTheme.secondaryColor
                                  : Colors.orange.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatDuration(_displaySeconds),
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (isPaused)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Timer paused',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange.shade600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ]

                  // Completed today badge (returning to screen after completing)
                  else if (_todayCompleted != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryColor.withAlpha(25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.secondaryColor.withAlpha(75),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppTheme.secondaryColor,
                            size: 36,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Workout Completed',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.secondaryColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatDuration(_todayCompleted!.elapsedSeconds),
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Skipped today badge
                  if (!_justCompleted &&
                      !isThisWorkoutActive &&
                      _todayCompleted == null &&
                      _skippedToday) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.accentColor.withAlpha(25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.accentColor.withAlpha(75),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.skip_next,
                            color: AppTheme.accentColor,
                            size: 48,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Skipped Today',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.accentColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Streak reset to 0',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Exercises
                  Text(
                    'Exercises (${workout.exercises.length})',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...workout.exercises.asMap().entries.map((entry) {
                    return _buildExerciseCard(entry.key + 1, entry.value);
                  }),

                  // History
                  if (!_loadingHistory && _history.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'History',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._history.take(5).map(_buildSessionCard),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),

          // Bottom action buttons
          Container(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: _buildBottomButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    // While loading history, show a loading indicator to avoid flashing wrong buttons
    if (_loadingHistory) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final workoutService = context.watch<WorkoutService>();
    final session = workoutService.activeSession;
    final isThisWorkout =
        session != null && session.workoutId == widget.workout.id;

    // Completed -> show "Start Over"
    if (_justCompleted || (!isThisWorkout && _todayCompleted != null)) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _startOver,
          icon: const Icon(Icons.replay),
          label: const Text('Start Over'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.secondaryColor,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );
    }

    // Currently running this workout -> show Pause button
    if (isThisWorkout && session.isActive) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _pauseWorkout,
          icon: const Icon(Icons.pause),
          label: const Text('Pause Workout'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );
    }

    // Paused this workout -> show Continue | Complete
    if (isThisWorkout && session.isPaused) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _resumeWorkout,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Continue'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _completeWorkout,
              icon: const Icon(Icons.check),
              label: const Text('Complete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      );
    }

    // Another workout is in progress
    if (workoutService.hasActiveSession &&
        workoutService.activeSession!.workoutId != widget.workout.id) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.block),
          label: const Text('Another workout in progress'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );
    }

    // Not scheduled for today -> block
    if (!_isScheduledForToday) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.event_busy),
          label: Text(
            'Scheduled for ${widget.workout.dayOfWeek ?? "another day"}',
          ),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );
    }

    // Skipped today -> allow cancel skip to start workout
    if (_skippedToday) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _cancelSkip,
              icon: const Icon(Icons.undo),
              label: const Text('Undo Skip'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                side: const BorderSide(color: AppTheme.primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () async {
                await _cancelSkip();
                if (!mounted) return;
                await _startWorkout();
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Instead'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      );
    }

    // Default -> Start Workout + Skip option
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _startWorkout,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Workout'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: _skipWorkout,
            child: const Text(
              'Skip Workout',
              style: TextStyle(
                color: AppTheme.accentColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderStat(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(
          text,
          style: TextStyle(
            color: Colors.white.withAlpha(230),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildExerciseCard(int index, Exercise exercise) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecorationOf(context),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withAlpha(25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: exercise.equipment != null
                  ? Icon(
                      EquipmentIcons.getIcon(exercise.equipment),
                      size: 18,
                      color: AppTheme.primaryColor,
                    )
                  : const Icon(
                      Icons.accessibility_new,
                      size: 18,
                      color: AppTheme.primaryColor,
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (exercise.equipment != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    exercise.equipment!,
                    style:
                        TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                  ),
                ] else ...[
                  const SizedBox(height: 4),
                  Text(
                    'Bodyweight',
                    style:
                        TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              exercise.durationSeconds != null
                  ? '${exercise.sets} x ${exercise.durationSeconds}s'
                  : '${exercise.sets} x ${exercise.reps}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard(WorkoutSession session) {
    final date = session.startedAt;
    final dateStr = '${date.month}/${date.day}/${date.year}';
    final duration = session.isCompleted
        ? _formatDuration(session.elapsedSeconds)
        : '--:--';

    String statusLabel;
    Color statusColor;
    IconData statusIcon;
    if (session.isCompleted) {
      statusLabel = 'Done';
      statusColor = AppTheme.secondaryColor;
      statusIcon = Icons.check_circle;
    } else if (session.isSkipped) {
      statusLabel = 'Skipped';
      statusColor = AppTheme.accentColor;
      statusIcon = Icons.skip_next;
    } else if (session.isPaused) {
      statusLabel = 'Paused';
      statusColor = Colors.orange;
      statusIcon = Icons.pause_circle_outline;
    } else {
      statusLabel = 'Stopped';
      statusColor = AppTheme.accentColor;
      statusIcon = Icons.cancel_outlined;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppTheme.cardDecorationOf(context),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              dateStr,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            duration,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withAlpha(25),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
