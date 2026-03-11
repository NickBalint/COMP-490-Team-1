import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/workout_service.dart';
import '../theme/app_theme.dart';
import '../theme/equipment_icons.dart';
import 'login_screen.dart';
import 'setup_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final workoutService = context.watch<WorkoutService>();
    final plan = workoutService.activePlan;

    return Container(
      color: AppTheme.backgroundColor,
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
                    // Avatar
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Center(
                        child: Text(
                          user?.email.substring(0, 1).toUpperCase() ?? 'U',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      user?.email ?? 'User',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.fitnessLevel ?? 'Fitness Enthusiast',
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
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
                      onTap: () {},
                    ),
                    _SettingItem(
                      icon: Icons.refresh,
                      title: 'Generate New Plan',
                      subtitle: 'Change equipment or fitness level',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const SetupScreen()),
                        );
                      },
                    ),
                  ],
                ),

              // Equipment
              if (user?.equipment != null && user!.equipment!.isNotEmpty)
                _buildSettingsSection(
                  'My Equipment',
                  user.equipment!
                      .map((eq) => _SettingItem(
                            icon: EquipmentIcons.getIcon(eq),
                            title: eq,
                            onTap: () {},
                          ))
                      .toList(),
                ),

              // Account
              _buildSettingsSection(
                'Account',
                [
                  _SettingItem(
                    icon: Icons.person_outline,
                    title: 'Edit Profile',
                    onTap: () =>
                        _showPlaceholderSnackbar(context, 'Edit Profile'),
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
                    onTap: () =>
                        _showPlaceholderSnackbar(context, 'Notifications'),
                  ),
                  _SettingItem(
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark Mode',
                    onTap: () =>
                        _showPlaceholderSnackbar(context, 'Dark Mode'),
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
                    onTap: () =>
                        _showPlaceholderSnackbar(context, 'Help Center'),
                  ),
                  _SettingItem(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    onTap: () =>
                        _showPlaceholderSnackbar(context, 'Privacy Policy'),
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
                    icon:
                        const Icon(Icons.logout, color: AppTheme.accentColor),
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
              const Text(
                'iFitness v1.0.0',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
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
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: AppTheme.cardDecoration,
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
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    subtitle: item.subtitle != null
                        ? Text(
                            item.subtitle!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          )
                        : null,
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppTheme.textSecondary,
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

  void _showPlaceholderSnackbar(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature - Coming soon!'),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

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
                  const Text(
                    'Workout History',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (sessions.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No workouts yet. Start your first workout!',
                          style: TextStyle(color: AppTheme.textSecondary),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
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
                await context.read<AuthService>().logOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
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
