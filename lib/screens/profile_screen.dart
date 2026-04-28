import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/ai_workout_service.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../services/workout_service.dart';
import '../theme/app_theme.dart';
// ThemeNotifier is exported from app_theme.dart
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isRegenerating = false;
  bool _preferencesLoaded = false;
  bool _isUploadingPhoto = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_preferencesLoaded) {
      _preferencesLoaded = true;
      context.read<AuthService>().loadPreferences();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final user = authService.currentUser;
    final workoutService = context.watch<WorkoutService>();
    final plan = workoutService.activePlan;

    return Stack(
      children: [
        Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  // Profile header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        // Avatar (tap to change)
                        GestureDetector(
                          onTap: _isUploadingPhoto
                              ? null
                              : () => _handlePickProfilePicture(context),
                          child: Stack(
                            children: [
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  gradient: user?.photoUrl == null
                                      ? AppTheme.primaryGradient
                                      : null,
                                  borderRadius: BorderRadius.circular(50),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(50),
                                  child: _buildAvatarContent(user),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Theme.of(context).scaffoldBackgroundColor,
                                      width: 2,
                                    ),
                                  ),
                                  child: _isUploadingPhoto
                                      ? const Padding(
                                          padding: EdgeInsets.all(6),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.camera_alt,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          user?.email ?? 'User',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.fitnessLevel ?? 'Fitness Enthusiast',
                          style: TextStyle(
                            fontSize: 16,
                            color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Current Plan info
                  if (plan != null)
                    _buildSettingsSection(
                      'Current Plan',
                      [
                        _SettingItem(
                          icon: Icons.auto_awesome,
                          title: plan.name,
                          subtitle:
                              '${plan.workouts.length} workouts/week • ${plan.fitnessLevel}',
                          onTap: () => _showCurrentPlan(context, plan),
                        ),
                        _SettingItem(
                          icon: Icons.refresh,
                          title: 'Generate New Plan',
                          subtitle: 'Regenerate with AI using current profile',
                          onTap: () => _handleRegeneratePlan(context),
                        ),
                      ],
                    ),

                  // Account
                  _buildSettingsSection(
                    'Account',
                    [
                      _SettingItem(
                        icon: Icons.person_outline,
                        title: 'Edit Profile',
                        onTap: () => _showEditProfileSheet(context),
                      ),
                      _SettingItem(
                        icon: Icons.lock_outline,
                        title: 'Change Password',
                        onTap: () => _handleChangePassword(context),
                      ),
                      _SettingItem(
                        icon: Icons.history,
                        title: 'Workout History',
                        onTap: () => _showWorkoutHistory(context),
                      ),
                    ],
                  ),

                  // Preferences
                  _buildSettingsSection(
                    'Preferences',
                    [
                      _SettingItem(
                        icon: Icons.notifications_outlined,
                        title: 'Notifications',
                        subtitle: authService.notificationsEnabled
                            ? 'Enabled'
                            : 'Disabled',
                        onTap: () => _showNotificationsDialog(context),
                      ),
                      _SettingItem(
                        icon: Icons.dark_mode_outlined,
                        title: 'Dark Mode',
                        subtitle:
                            authService.darkModeEnabled ? 'On' : 'Off',
                        onTap: () => _showDarkModeDialog(context),
                      ),
                    ],
                  ),

                  // Support
                  _buildSettingsSection(
                    'Support',
                    [
                      _SettingItem(
                        icon: Icons.help_outline,
                        title: 'Help Center',
                        onTap: () => _showHelpCenter(context),
                      ),
                      _SettingItem(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy Policy',
                        onTap: () => _showPrivacyPolicy(context),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  // Logout button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _handleLogout(context),
                        icon: const Icon(Icons.logout,
                            color: AppTheme.accentColor),
                        label: const Text(
                          'Log Out',
                          style: TextStyle(color: AppTheme.accentColor),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.accentColor),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // App version
                  Text(
                    'iFitness v1.0.0',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
        // Loading overlay for plan regeneration
        if (_isRegenerating)
          Container(
            color: Colors.black54,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(32),
                margin: const EdgeInsets.symmetric(horizontal: 48),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            AppTheme.primaryColor),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Generating New Plan...',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Our AI is crafting a new\npersonalized workout plan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSettingsSection(String title, List<_SettingItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: AppTheme.cardDecorationOf(context),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return Column(
                children: [
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withAlpha(25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.icon,
                        color: AppTheme.primaryColor,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    subtitle: item.subtitle != null
                        ? Text(
                            item.subtitle!,
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                            ),
                          )
                        : null,
                    trailing: Icon(
                      Icons.chevron_right,
                      color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                    ),
                    onTap: item.onTap,
                  ),
                  if (index < items.length - 1)
                    Divider(
                      height: 1,
                      indent: 72,
                      color: Colors.grey.shade200,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ─── View Current Plan ─────────────────────────────────

  void _showCurrentPlan(BuildContext context, WorkoutPlan plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.9,
          builder: (ctx, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    plan.name,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${plan.fitnessLevel} • ${plan.workouts.length} workouts/week',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildPlanStat('${plan.workouts.length}', 'Workouts'),
                      _buildPlanStat(
                        '${plan.workouts.fold(0, (sum, w) => sum + w.durationMinutes)}',
                        'Minutes',
                      ),
                      _buildPlanStat(
                        '${plan.workouts.fold(0, (sum, w) => sum + w.caloriesBurn)}',
                        'Calories',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: plan.workouts.length,
                      itemBuilder: (context, index) {
                        final workout = plan.workouts[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    workout.imageIcon,
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (workout.dayOfWeek != null)
                                          Text(
                                            workout.dayOfWeek!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.primaryColor,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        Text(
                                          workout.name,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Theme.of(context).colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryColor.withAlpha(25),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      workout.difficulty,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.timer_outlined,
                                      size: 14, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${workout.durationMinutes} min',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                                  ),
                                  const SizedBox(width: 12),
                                  Icon(Icons.local_fire_department,
                                      size: 14, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${workout.caloriesBurn} cal',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                                  ),
                                  const SizedBox(width: 12),
                                  Icon(Icons.fitness_center,
                                      size: 14, color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${workout.exercises.length} exercises',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPlanStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
          ),
        ),
      ],
    );
  }

  // ─── 1. Regenerate Workout Plan ─────────────────────────

  void _handleRegeneratePlan(BuildContext context) {
    final user = context.read<AuthService>().currentUser;
    if (user == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Generate New Plan'),
        content: Text(
          'This will replace your current workout plan with a new AI-generated plan based on your ${user.fitnessLevel ?? "current"} fitness level and equipment.\n\nAll existing workout sessions for this plan will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _regeneratePlan(context);
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }

  Future<void> _regeneratePlan(BuildContext context) async {
    final authService = context.read<AuthService>();
    final workoutService = context.read<WorkoutService>();
    final messenger = ScaffoldMessenger.of(context);
    final user = authService.currentUser;
    if (user == null) return;

    final fitnessLevel = user.fitnessLevel ?? 'Intermediate';
    final equipment = user.equipment ?? ['No Equipment'];

    setState(() => _isRegenerating = true);

    try {
      // Generate new workouts via AI (with fallback)
      List<Workout> workouts;
      String source;
      try {
        workouts = await AIWorkoutService.generateWorkoutPlan(
          fitnessLevel: fitnessLevel,
          equipment: equipment,
        );
        source = 'ai';
      } catch (_) {
        workouts = WorkoutService.getFallbackWorkouts(fitnessLevel, equipment);
        source = 'fallback';
      }

      if (!mounted) return;

      // Delete old plan and sessions
      await workoutService.deleteActivePlanAndSessions();

      // Save new plan
      final plan = WorkoutPlan(
        id: '',
        name: 'AI Workout Plan',
        createdAt: DateTime.now(),
        fitnessLevel: fitnessLevel,
        equipment: equipment,
        isActive: true,
        source: source,
        workouts: workouts,
      );
      await workoutService.savePlan(plan);

      if (!mounted) return;

      setState(() => _isRegenerating = false);

      messenger.showSnackBar(
        SnackBar(
          content: Text(source == 'ai'
              ? 'New AI workout plan generated!'
              : 'New workout plan generated (starter plan).'),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor: AppTheme.secondaryColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isRegenerating = false);

      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to generate plan: $e'),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor: AppTheme.accentColor,
        ),
      );
    }
  }

  // ─── Profile Picture ───────────────────────────────────

  Widget _buildAvatarContent(User? user) {
    final photoUrl = user?.photoUrl;
    if (photoUrl != null && photoUrl.isNotEmpty) {
      try {
        final bytes = base64Decode(photoUrl);
        return Image.memory(
          bytes,
          width: 100,
          height: 100,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        );
      } catch (_) {
        // Fall through to default avatar
      }
    }
    return Center(
      child: Text(
        user?.email.substring(0, 1).toUpperCase() ?? 'U',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 40,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _handlePickProfilePicture(BuildContext context) async {
    final authService = context.read<AuthService>();
    final messenger = ScaffoldMessenger.of(context);

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            if (authService.currentUser?.photoUrl != null)
              ListTile(
                leading: const Icon(Icons.delete_outline,
                    color: AppTheme.accentColor),
                title: const Text('Remove photo',
                    style: TextStyle(color: AppTheme.accentColor)),
                onTap: () => Navigator.pop(ctx, null),
              ),
          ],
        ),
      ),
    );

    if (!context.mounted) return;

    // Handle removal
    if (source == null) {
      if (authService.currentUser?.photoUrl == null) return;
      setState(() => _isUploadingPhoto = true);
      try {
        await authService.updatePhotoUrl(null);
      } finally {
        if (mounted) setState(() => _isUploadingPhoto = false);
      }
      return;
    }

    // Pick image
    final picker = ImagePicker();
    final XFile? picked;
    try {
      picked = await picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 70,
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to pick image: $e'),
          backgroundColor: AppTheme.accentColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (picked == null) return;

    setState(() => _isUploadingPhoto = true);
    try {
      final bytes = await File(picked.path).readAsBytes();
      // Firestore documents are capped at ~1MB; enforce a safe limit for the
      // base64 payload (base64 adds ~33% overhead).
      if (bytes.lengthInBytes > 700 * 1024) {
        throw Exception('Image too large. Please choose a smaller photo.');
      }
      final encoded = base64Encode(bytes);
      await authService.updatePhotoUrl(encoded);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Profile picture updated!'),
          backgroundColor: AppTheme.secondaryColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to upload: $e'),
          backgroundColor: AppTheme.accentColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  // ─── Change Password ───────────────────────────────────

  Future<void> _handleChangePassword(BuildContext context) async {
    final authService = context.read<AuthService>();
    final email = authService.currentUser?.email;
    if (email == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Change Password'),
        content: Text(
          'We will send a password reset link to $email. Follow the link to set a new password.',
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send Link'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final error = await authService.sendPasswordResetEmail(email);

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Password reset link sent to $email. Check your inbox.',
        ),
        backgroundColor:
            error == null ? AppTheme.secondaryColor : AppTheme.accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ─── 2. Edit Profile ────────────────────────────────────

  void _showEditProfileSheet(BuildContext context) {
    final authService = context.read<AuthService>();
    final user = authService.currentUser;
    if (user == null) return;

    String selectedLevel = user.fitnessLevel ?? 'Intermediate';
    final selectedEquipment = Set<String>.from(user.equipment ?? []);

    const fitnessLevels = [
      {'level': 'Beginner', 'description': 'New to fitness or returning after a long break'},
      {'level': 'Intermediate', 'description': 'Regular exercise for 6+ months'},
      {'level': 'Advanced', 'description': 'Consistent training for 2+ years'},
    ];

    const equipmentOptions = [
      'No Equipment',
      'Dumbbells',
      'Barbell',
      'Kettlebell',
      'Resistance Bands',
      'Pull-up Bar',
      'Yoga Mat',
      'Bench',
      'Cable Machine',
      'Stability Ball',
      'Medicine Ball',
      'Jump Rope',
      'Battle Ropes',
      'Treadmill',
      'Exercise Bike',
      'Rowing Machine',
      'Foam Roller',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.75,
              maxChildSize: 0.9,
              builder: (ctx, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle bar
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Edit Profile',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          children: [
                            // Fitness Level
                            Text(
                              'Fitness Level',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...fitnessLevels.map((level) {
                              final isSelected =
                                  selectedLevel == level['level'];
                              return GestureDetector(
                                onTap: () {
                                  setSheetState(() {
                                    selectedLevel = level['level']!;
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primaryColor.withAlpha(25)
                                        : Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primaryColor
                                          : Colors.grey.shade200,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              level['level']!,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: isSelected
                                                    ? AppTheme.primaryColor
                                                    : Theme.of(context).colorScheme.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              level['description']!,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        const Icon(Icons.check_circle,
                                            color: AppTheme.primaryColor),
                                    ],
                                  ),
                                ),
                              );
                            }),

                            const SizedBox(height: 20),
                            // Equipment
                            Text(
                              'Equipment',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: equipmentOptions.map((eq) {
                                final isSelected =
                                    selectedEquipment.contains(eq);
                                final isNoEquipment = eq == 'No Equipment';
                                final noEquipmentSelected =
                                    selectedEquipment.contains('No Equipment');
                                // Lock all other chips when "No Equipment" is selected.
                                final isDisabled =
                                    noEquipmentSelected && !isNoEquipment;
                                return GestureDetector(
                                  onTap: isDisabled
                                      ? null
                                      : () {
                                          setSheetState(() {
                                            if (isSelected) {
                                              selectedEquipment.remove(eq);
                                            } else {
                                              if (isNoEquipment) {
                                                // Selecting "No Equipment" clears every other selection.
                                                selectedEquipment.clear();
                                              } else {
                                                // Selecting any real equipment clears "No Equipment".
                                                selectedEquipment
                                                    .remove('No Equipment');
                                              }
                                              selectedEquipment.add(eq);
                                            }
                                          });
                                        },
                                  child: Opacity(
                                    opacity: isDisabled ? 0.4 : 1.0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppTheme.primaryColor
                                            : Theme.of(context).colorScheme.surface,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppTheme.primaryColor
                                              : Colors.grey.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (isDisabled) ...[
                                            const Icon(
                                              Icons.lock_outline,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          Text(
                                            eq,
                                            style: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : Theme.of(context).colorScheme.onSurface,
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: selectedEquipment.isEmpty
                              ? null
                              : () async {
                                  await authService.updateProfile(
                                    fitnessLevel: selectedLevel,
                                    equipment: selectedEquipment.toList(),
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                          'Profile updated successfully!'),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      backgroundColor:
                                          AppTheme.secondaryColor,
                                    ),
                                  );
                                },
                          child: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ─── 3. Notifications ───────────────────────────────────

  void _showNotificationsDialog(BuildContext context) {
    final authService = context.read<AuthService>();
    final workoutService = context.read<WorkoutService>();
    final notificationService = NotificationService();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final enabled = authService.notificationsEnabled;
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Notifications'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Receive a workout reminder at 9 AM local time on each day you have a scheduled workout.',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface.withAlpha(153), fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    title: const Text('Workout Reminders'),
                    subtitle: Text(enabled ? 'Enabled' : 'Disabled'),
                    value: enabled,
                    activeTrackColor: AppTheme.primaryColor.withAlpha(128),
                    thumbColor: WidgetStateProperty.resolveWith((states) =>
                        states.contains(WidgetState.selected)
                            ? AppTheme.primaryColor
                            : null),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) async {
                      if (value) {
                        final granted =
                            await notificationService.requestPermissions();
                        if (!granted) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Notification permission denied. Please enable it in system settings.',
                              ),
                              backgroundColor: AppTheme.accentColor,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          );
                          return;
                        }
                        await notificationService.scheduleWorkoutReminders(
                          workoutService.activePlan,
                        );
                      } else {
                        await notificationService.cancelAll();
                      }
                      await authService.toggleNotifications(value);
                      setDialogState(() {});
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ─── 4. Dark Mode ──────────────────────────────────────

  void _showDarkModeDialog(BuildContext context) {
    final authService = context.read<AuthService>();
    final themeNotifier = context.read<ThemeNotifier>();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final enabled = authService.darkModeEnabled;
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: const Text('Dark Mode'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Toggle dark mode for a more comfortable viewing experience in low-light environments.',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    title: const Text('Dark Mode'),
                    subtitle: Text(enabled ? 'On' : 'Off'),
                    value: enabled,
                    activeTrackColor: AppTheme.primaryColor.withAlpha(128),
                    thumbColor: WidgetStateProperty.resolveWith((states) =>
                        states.contains(WidgetState.selected)
                            ? AppTheme.primaryColor
                            : null),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) {
                      authService.setDarkMode(value);
                      themeNotifier.setDarkMode(value);
                      setDialogState(() {});
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ─── 5. Help Center ────────────────────────────────────

  void _showHelpCenter(BuildContext context) {
    const faqItems = [
      {
        'question': 'How do I start a workout?',
        'answer':
            'Go to the Home screen, find your scheduled workout for today, and tap "Start Workout". Follow the exercises listed and mark the workout as complete when you\'re done.',
      },
      {
        'question': 'How is my workout plan generated?',
        'answer':
            'Your workout plan is generated by AI based on your fitness level and available equipment. You can regenerate it anytime from your Profile screen by tapping "Generate New Plan".',
      },
      {
        'question': 'How do I change my fitness level or equipment?',
        'answer':
            'Go to Profile > Edit Profile. From there you can update your fitness level and select different equipment. After updating, consider regenerating your workout plan to match your new settings.',
      },
      {
        'question': 'What happens if I skip a workout?',
        'answer':
            'Skipping a workout resets your streak to 0. The skipped workout will be recorded in your workout history. You can cancel a skip if you change your mind.',
      },
      {
        'question': 'How are calories calculated?',
        'answer':
            'Calorie estimates are provided by the AI based on the type of exercises, duration, and intensity level of each workout. These are approximate values.',
      },
      {
        'question': 'Can I use the app offline?',
        'answer':
            'Basic features work offline thanks to Firestore caching. However, generating new AI workout plans requires an internet connection.',
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          builder: (ctx, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Help Center',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Frequently Asked Questions',
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: faqItems.map((faq) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 4),
                            childrenPadding: const EdgeInsets.fromLTRB(
                                16, 0, 16, 16),
                            shape: const Border(),
                            title: Text(
                              faq['question']!,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            children: [
                              Text(
                                faq['answer']!,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─── 6. Privacy Policy ─────────────────────────────────

  void _showPrivacyPolicy(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          builder: (ctx, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Privacy Policy',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Last updated: March 25, 2026',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: const [
                        _PolicySection(
                          title: '1. Information We Collect',
                          body:
                              'We collect information you provide when creating an account, including your email address, fitness level, and available equipment. We also collect workout data such as completed sessions, duration, and calorie estimates to provide personalized fitness tracking.',
                        ),
                        _PolicySection(
                          title: '2. How We Use Your Information',
                          body:
                              'Your information is used to personalize your workout plans, track your fitness progress, and improve the app experience. We use AI services (OpenAI) to generate workout plans based on your fitness profile. Your fitness data is sent to OpenAI solely for plan generation and is not stored by third parties.',
                        ),
                        _PolicySection(
                          title: '3. Data Storage',
                          body:
                              'Your data is stored securely using Google Firebase (Firestore and Authentication). All data is encrypted in transit and at rest. Your account data is stored in the United States in compliance with Firebase data residency policies.',
                        ),
                        _PolicySection(
                          title: '4. Data Sharing',
                          body:
                              'We do not sell, trade, or share your personal information with third parties except as necessary to provide the service (Firebase for storage, OpenAI for workout plan generation). We may disclose information if required by law.',
                        ),
                        _PolicySection(
                          title: '5. Your Rights',
                          body:
                              'You can access, update, or delete your profile information at any time through the app. You may delete your account by contacting support. Upon account deletion, all associated data will be permanently removed.',
                        ),
                        _PolicySection(
                          title: '6. Contact Us',
                          body:
                              'If you have questions about this privacy policy or your data, please contact us at support@ifitness.app.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─── Workout History (unchanged) ────────────────────────

  void _showWorkoutHistory(BuildContext context) async {
    final sessions =
        await context.read<WorkoutService>().getSessionHistory(limit: 30);

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Workout History',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (sessions.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          'No workouts yet. Start your first workout!',
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: sessions.length,
                        itemBuilder: (context, index) {
                          final s = sessions[index];
                          final date = s.startedAt;
                          final dateStr =
                              '${date.month}/${date.day}/${date.year}';
                          final duration = s.isCompleted
                              ? '${s.durationMinutes} min'
                              : '--';

                          IconData statusIcon;
                          Color statusColor;
                          String statusLabel;
                          if (s.isCompleted) {
                            statusIcon = Icons.check_circle;
                            statusColor = AppTheme.secondaryColor;
                            statusLabel = 'Done';
                          } else if (s.isSkipped) {
                            statusIcon = Icons.skip_next;
                            statusColor = AppTheme.accentColor;
                            statusLabel = 'Skipped';
                          } else if (s.isPaused) {
                            statusIcon = Icons.pause_circle_outline;
                            statusColor = Colors.orange;
                            statusLabel = 'Paused';
                          } else if (s.isActive) {
                            statusIcon = Icons.play_circle_outline;
                            statusColor = AppTheme.primaryColor;
                            statusLabel = 'Active';
                          } else {
                            statusIcon = Icons.cancel_outlined;
                            statusColor = AppTheme.accentColor;
                            statusLabel = 'Stopped';
                          }

                          return ListTile(
                            leading: Icon(
                              statusIcon,
                              color: statusColor,
                            ),
                            title: Text(s.workoutName),
                            subtitle: Text('$dateStr • $statusLabel'),
                            trailing: Text(
                              duration,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─── Logout ─────────────────────────────────────────────

  void _handleLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Log Out'),
          content: const Text('Are you sure you want to log out?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                // Capture services and navigator before awaiting
                final chatService = context.read<ChatService>();
                final authService = context.read<AuthService>();
                final navigator = Navigator.of(context);

                // Clear in-memory chat history so the next user doesn't see it
                chatService.clearMessages();
                // Cancel any scheduled workout reminders
                await NotificationService().cancelAll();
                await authService.logOut();
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentColor,
              ),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );
  }
}

class _SettingItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  _SettingItem({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
}

class _PolicySection extends StatelessWidget {
  final String title;
  final String body;

  const _PolicySection({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
