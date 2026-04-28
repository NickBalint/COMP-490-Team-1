import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../main.dart' show routeObserver;
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/notification_inbox_service.dart';
import '../services/workout_service.dart';
import '../theme/app_theme.dart';
import '../utils/pst_time.dart';
import 'notifications_screen.dart';
import 'workout_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  Map<String, Map<String, dynamic>> _weekStatuses = {};
  int _weekCalories = 0;
  bool _statusesLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribe to the route observer so we get didPopNext whenever a route
    // pushed on top of us (e.g. WorkoutDetailScreen) pops back.
    final route = ModalRoute.of(context);
    if (route is ModalRoute<void>) {
      routeObserver.subscribe(this, route);
    }
    // Initial load only. Subsequent reloads are triggered by didPopNext.
    if (!_statusesLoaded) {
      _loadWeekStatuses();
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  /// Fires when a route pushed on top of HomeScreen pops back, exposing this
  /// route again. Runs *before* HomeScreen is visible to the user, so we can
  /// flip to skeleton state without a flash of stale data, then refresh.
  @override
  void didPopNext() {
    setState(() => _statusesLoaded = false);
    _refreshAfterReturn();
  }

  Future<void> _refreshAfterReturn() async {
    if (!mounted) return;
    await context.read<AuthService>().refreshUser();
    if (!mounted) return;
    await _loadWeekStatuses();
  }

  Future<void> _loadWeekStatuses() async {
    final workoutService = context.read<WorkoutService>();
    // Load both in parallel — they hit the same date range so cost is
    // similar to a single roundtrip in practice.
    final results = await Future.wait([
      workoutService.getWeekSessionStatuses(),
      workoutService.getWeekCaloriesBurned(),
    ]);
    if (mounted) {
      setState(() {
        _weekStatuses = results[0] as Map<String, Map<String, dynamic>>;
        _weekCalories = results[1] as int;
        _statusesLoaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final workoutService = context.watch<WorkoutService>();
    final plan = workoutService.activePlan;
    final todaysWorkout = workoutService.todaysWorkout;

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: workoutService.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getGreeting(),
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user?.email ?? 'Athlete',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Consumer<NotificationInboxService>(
                            builder: (context, inbox, _) {
                              final count = inbox.unreadCount;
                              return Material(
                                color: AppTheme.primaryColor.withAlpha(25),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const NotificationsScreen(),
                                      ),
                                    );
                                  },
                                  child: SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        const Icon(
                                          Icons.notifications_outlined,
                                          color: AppTheme.primaryColor,
                                        ),
                                        if (count > 0)
                                          Positioned(
                                            top: 8,
                                            right: 8,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 2,
                                              ),
                                              constraints: const BoxConstraints(
                                                minWidth: 16,
                                                minHeight: 16,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.accentColor,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                count > 9 ? '9+' : '$count',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  height: 1.1,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // Progress Card
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: AppTheme.gradientCardDecoration,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.trending_up,
                                    color: Colors.white, size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'Your Progress',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildProgressItem(
                                  user?.workoutsCompleted ?? 0,
                                  'Workouts',
                                  Icons.fitness_center,
                                ),
                                _buildProgressItem(
                                  user?.streakDays ?? 0,
                                  'Day Streak',
                                  Icons.local_fire_department,
                                ),
                                _buildProgressItem(
                                  _weekCalories,
                                  'Cal This Week',
                                  Icons.bolt,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // No plan state
                    if (plan == null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(32),
                          decoration: AppTheme.cardDecorationOf(context),
                          child: Column(
                            children: [
                              Icon(Icons.fitness_center,
                                  size: 48, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                              const SizedBox(height: 16),
                              Text(
                                'No workout plan yet',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Generate a plan from your profile to get started!',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Today's Workout
                    if (!_statusesLoaded && plan != null) ...[
                      // Skeleton for today's workout card
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: _buildSkeletonCard(context, height: 120),
                      ),
                    ] else if (todaysWorkout != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          "Today's Workout",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: _buildTodayWorkoutCard(context, todaysWorkout),
                      ),
                    ] else if (plan != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: AppTheme.cardDecorationOf(context),
                          child: Row(
                            children: [
                              const Icon(Icons.self_improvement,
                                  color: AppTheme.secondaryColor, size: 32),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rest Day',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Recovery is part of the process. Take it easy today!',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    if (plan != null) ...[
                      const SizedBox(height: 32),

                      // Full weekly plan
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Weekly Plan',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: plan.source == 'ai'
                                    ? AppTheme.primaryColor.withAlpha(25)
                                    : Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                plan.source == 'ai'
                                    ? 'BY IFITNESS AI'
                                    : 'Starter Plan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: plan.source == 'ai'
                                      ? AppTheme.primaryColor
                                      : Colors.orange.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Skeleton or real schedule
                      if (!_statusesLoaded)
                        ...List.generate(
                          plan.workouts.length.clamp(0, 7),
                          (_) => Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 6),
                            child: _buildSkeletonCard(context, height: 82),
                          ),
                        )
                      else
                        ..._buildFullWeekSchedule(context, plan),
                    ],

                    const SizedBox(height: 100),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSkeletonCard(BuildContext context, {required double height}) {
    final shimmerBase = Theme.of(context).colorScheme.onSurface.withAlpha(15);
    final shimmerHighlight = Theme.of(context).colorScheme.onSurface.withAlpha(30);
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: shimmerBase,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _ShimmerEffect(
          baseColor: shimmerBase,
          highlightColor: shimmerHighlight,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: shimmerBase,
            ),
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = PstTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Widget _buildProgressItem(int value, String label, IconData icon) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: value),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, animatedValue, _) {
            return Text(
              '$animatedValue',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withAlpha(200),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildTodayWorkoutCard(BuildContext context, Workout workout) {
    final sessionData = _weekStatuses[workout.id];
    final sessionStatus = sessionData?['status'] as String?;
    final elapsedSeconds = sessionData?['elapsedSeconds'] as int?;
    final isCompleted = sessionStatus == 'completed';
    final isSkipped = sessionStatus == 'skipped';
    final isInProgress =
        sessionStatus == 'active' || sessionStatus == 'paused';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutDetailScreen(workout: workout),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: AppTheme.cardDecorationOf(context),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: isCompleted
                    ? const LinearGradient(
                        colors: [AppTheme.secondaryColor, Color(0xFF2BB583)])
                    : isSkipped
                        ? LinearGradient(
                            colors: [AppTheme.accentColor, Colors.red.shade300])
                        : AppTheme.accentGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 36)
                    : isSkipped
                        ? const Icon(Icons.skip_next,
                            color: Colors.white, size: 36)
                        : Text(
                            workout.imageIcon,
                            style: const TextStyle(fontSize: 36),
                          ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppTheme.secondaryColor.withAlpha(25)
                          : isSkipped
                              ? AppTheme.accentColor.withAlpha(25)
                              : isInProgress
                                  ? AppTheme.primaryColor.withAlpha(25)
                                  : AppTheme.secondaryColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isCompleted
                          ? 'COMPLETED'
                          : isSkipped
                              ? 'SKIPPED'
                              : isInProgress
                                  ? 'IN PROGRESS'
                                  : 'TODAY',
                      style: TextStyle(
                        color: isCompleted
                            ? AppTheme.secondaryColor
                            : isSkipped
                                ? AppTheme.accentColor
                                : isInProgress
                                    ? AppTheme.primaryColor
                                    : AppTheme.secondaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    workout.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.timer_outlined,
                          size: 16, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                      const SizedBox(width: 4),
                      Text(
                        isCompleted && elapsedSeconds != null
                            ? '${(elapsedSeconds / 60).ceil()} min'
                            : '${workout.durationMinutes} min',
                        style: TextStyle(
                            color: isCompleted
                                ? AppTheme.secondaryColor
                                : Theme.of(context).colorScheme.onSurface.withAlpha(153),
                            fontSize: 14,
                            fontWeight:
                                isCompleted ? FontWeight.w600 : FontWeight.normal),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.local_fire_department,
                          size: 16, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                      const SizedBox(width: 4),
                      Text(
                        '${workout.caloriesBurn} cal',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface.withAlpha(153), fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppTheme.secondaryColor
                    : isSkipped
                        ? AppTheme.accentColor
                        : AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isCompleted
                    ? Icons.check
                    : isSkipped
                        ? Icons.skip_next
                        : isInProgress
                            ? Icons.pause
                            : Icons.play_arrow,
                color: Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleItem(BuildContext context, Workout workout,
      String dayName, bool isToday, Map<String, dynamic>? sessionData) {
    final sessionStatus = sessionData?['status'] as String?;
    final elapsedSeconds = sessionData?['elapsedSeconds'] as int?;
    final isCompleted = sessionStatus == 'completed';
    final isSkipped = sessionStatus == 'skipped';
    final isInProgress =
        sessionStatus == 'active' || sessionStatus == 'paused';

    // Determine day box color
    Color dayBoxColor;
    Color dayTextColor;
    Widget dayContent;

    if (isCompleted) {
      dayBoxColor = AppTheme.secondaryColor; // green
      dayTextColor = Colors.white;
      dayContent = const Icon(Icons.check, color: Colors.white, size: 24);
    } else if (isSkipped) {
      dayBoxColor = AppTheme.accentColor; // red
      dayTextColor = Colors.white;
      dayContent = const Icon(Icons.skip_next, color: Colors.white, size: 24);
    } else if (isInProgress) {
      dayBoxColor = AppTheme.primaryColor; // purple
      dayTextColor = Colors.white;
      dayContent = Text(dayName.substring(0, 3),
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600, color: dayTextColor));
    } else if (isToday) {
      dayBoxColor = AppTheme.primaryColor;
      dayTextColor = Colors.white;
      dayContent = Text(dayName.substring(0, 3),
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600, color: dayTextColor));
    } else {
      dayBoxColor = AppTheme.primaryColor.withAlpha(25);
      dayTextColor = AppTheme.primaryColor;
      dayContent = Text(dayName.substring(0, 3),
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w600, color: dayTextColor));
    }

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorkoutDetailScreen(workout: workout),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecorationOf(context),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: dayBoxColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: dayContent),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        workout.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (isSkipped) ...[
                        const SizedBox(width: 8),
                        const Text(
                          'Skipped',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.accentColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isCompleted && elapsedSeconds != null
                        ? '${(elapsedSeconds / 60).ceil()} min • ${workout.category}'
                        : '${workout.durationMinutes} min • ${workout.category}',
                    style: TextStyle(
                      color: isCompleted
                          ? AppTheme.secondaryColor
                          : Theme.of(context).colorScheme.onSurface.withAlpha(153),
                      fontSize: 14,
                      fontWeight:
                          isCompleted ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ],
        ),
      ),
    );
  }

  static const _allDays = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  List<Widget> _buildFullWeekSchedule(BuildContext context, WorkoutPlan plan) {
    final today = PstTime.todayName();
    final workoutsByDay = <String, Workout>{};
    for (final w in plan.workouts) {
      if (w.dayOfWeek != null) {
        workoutsByDay[w.dayOfWeek!] = w;
      }
    }

    return _allDays.map((dayName) {
      final workout = workoutsByDay[dayName];
      final isToday = dayName == today;

      if (workout != null) {
        final sessionData = _weekStatuses[workout.id];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
          child: _buildScheduleItem(
            context,
            workout,
            dayName,
            isToday,
            sessionData,
          ),
        );
      } else {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
          child: _buildRestDayItem(dayName, isToday),
        );
      }
    }).toList();
  }

  Widget _buildRestDayItem(String dayName, bool isToday) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecorationOf(context),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isToday
                  ? AppTheme.secondaryColor
                  : AppTheme.secondaryColor.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: isToday
                  ? const Icon(Icons.self_improvement,
                      color: Colors.white, size: 24)
                  : Text(
                      dayName.substring(0, 3),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rest Day',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isToday
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurface.withAlpha(153),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isToday ? 'Recovery day — take it easy!' : 'Recovery',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShimmerEffect extends StatefulWidget {
  final Color baseColor;
  final Color highlightColor;
  final Widget child;

  const _ShimmerEffect({
    required this.baseColor,
    required this.highlightColor,
    required this.child,
  });

  @override
  State<_ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<_ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: [
                (_controller.value - 0.3).clamp(0.0, 1.0),
                _controller.value,
                (_controller.value + 0.3).clamp(0.0, 1.0),
              ],
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcATop,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
