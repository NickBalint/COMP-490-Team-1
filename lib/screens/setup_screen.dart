import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'workout_plan_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int _currentStep = 0;
  String? _selectedFitnessLevel;
  final Set<String> _selectedEquipment = {};

  final List<Map<String, dynamic>> _fitnessLevels = [
    {
      'level': 'Beginner',
      'icon': Icons.directions_walk,
      'description': 'New to fitness or returning after a long break',
    },
    {
      'level': 'Intermediate',
      'icon': Icons.directions_run,
      'description': 'Regular exercise for 6+ months',
    },
    {
      'level': 'Advanced',
      'icon': Icons.sports_martial_arts,
      'description': 'Consistent training for 2+ years',
    },
  ];

  final List<Map<String, dynamic>> _equipment = [
    {'name': 'No Equipment', 'icon': Icons.accessibility_new},
    {'name': 'Dumbbells', 'icon': Icons.fitness_center},
    {'name': 'Barbell', 'icon': Icons.horizontal_rule},
    {'name': 'Kettlebell', 'icon': Icons.monitor_weight},
    {'name': 'Resistance Bands', 'icon': Icons.cable},
    {'name': 'Pull-up Bar', 'icon': Icons.linear_scale},
    {'name': 'Yoga Mat', 'icon': Icons.self_improvement},
    {'name': 'Bench', 'icon': Icons.event_seat},
    {'name': 'Cable Machine', 'icon': Icons.settings_input_hdmi},
    {'name': 'Stability Ball', 'icon': Icons.circle_outlined},
    {'name': 'Medicine Ball', 'icon': Icons.sports_basketball},
    {'name': 'Jump Rope', 'icon': Icons.loop},
    {'name': 'Battle Ropes', 'icon': Icons.waves},
    {'name': 'Treadmill', 'icon': Icons.directions_run},
    {'name': 'Exercise Bike', 'icon': Icons.pedal_bike},
    {'name': 'Rowing Machine', 'icon': Icons.rowing},
    {'name': 'Foam Roller', 'icon': Icons.view_stream},
  ];

  Future<void> _handleSubmit() async {
    if (_selectedFitnessLevel == null || _selectedEquipment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all selections'),
          backgroundColor: AppTheme.accentColor,
        ),
      );
      return;
    }

    final authService = context.read<AuthService>();
    await authService.completeSetup(
      fitnessLevel: _selectedFitnessLevel!,
      equipment: _selectedEquipment.toList(),
    );

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => WorkoutPlanScreen(
          fitnessLevel: _selectedFitnessLevel!,
          equipment: _selectedEquipment.toList(),
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: _currentStep >= 1
                                ? AppTheme.primaryColor
                                : Theme.of(context).colorScheme.onSurface.withAlpha(77),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Step ${_currentStep + 1} of 2',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: _currentStep == 0 
                  ? _buildFitnessLevelStep() 
                  : _buildEquipmentStep(),
            ),
            // Navigation buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  if (_currentStep > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _currentStep--),
                        child: const Text('Back'),
                      ),
                    ),
                  if (_currentStep > 0) const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _currentStep == 0
                          ? (_selectedFitnessLevel != null 
                              ? () => setState(() => _currentStep++) 
                              : null)
                          : (_selectedEquipment.isNotEmpty 
                              ? _handleSubmit 
                              : null),
                      child: Text(_currentStep == 0 ? 'Continue' : 'Generate Plan'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFitnessLevelStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "What's your fitness level?",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "This helps us personalize your workout plan",
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ),
          const SizedBox(height: 32),
          ..._fitnessLevels.map((level) => _buildFitnessLevelCard(level)),
        ],
      ),
    );
  }

  Widget _buildFitnessLevelCard(Map<String, dynamic> level) {
    final isSelected = _selectedFitnessLevel == level['level'];
    return GestureDetector(
      onTap: () => setState(() => _selectedFitnessLevel = level['level']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isSelected 
                    ? AppTheme.primaryColor 
                    : AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                level['icon'],
                color: isSelected ? Colors.white : AppTheme.primaryColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    level['level'],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? AppTheme.primaryColor : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    level['description'],
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: AppTheme.primaryColor,
                size: 28,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEquipmentStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What equipment do you have?',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Select all that apply",
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
            ),
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _equipment.map((eq) => _buildEquipmentChip(eq)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipmentChip(Map<String, dynamic> equipment) {
    final name = equipment['name'] as String;
    final isSelected = _selectedEquipment.contains(name);
    final isNoEquipment = name == 'No Equipment';
    final noEquipmentSelected = _selectedEquipment.contains('No Equipment');
    // Lock all other chips when "No Equipment" is selected.  
    final isDisabled = noEquipmentSelected && !isNoEquipment;

    return GestureDetector(
      onTap: isDisabled
          ? null
          : () {
              setState(() {
                if (isSelected) {
                  _selectedEquipment.remove(name);
                } else {
                  if (isNoEquipment) {
                    // Selecting "No Equipment" clears every other selection.
                    _selectedEquipment.clear();
                  } else {
                    // Selecting any real equipment clears "No Equipment".
                    _selectedEquipment.remove('No Equipment');
                  }
                  _selectedEquipment.add(name);
                }
              });
            },
      child: Opacity(
        opacity: isDisabled ? 0.4 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDisabled ? Icons.lock_outline : equipment['icon'],
                size: 20,
                color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 8),
              Text(
                name,
                style: TextStyle(
                  color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
