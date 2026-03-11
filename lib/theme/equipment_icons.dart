import 'package:flutter/material.dart';

/// Consistent equipment-to-icon mapping used across the entire app.
class EquipmentIcons {
  static IconData getIcon(String? equipment) {
    if (equipment == null) return Icons.accessibility_new;
    switch (equipment.toLowerCase()) {
      case 'no equipment':
        return Icons.accessibility_new;
      case 'dumbbells':
      case 'dumbbell':
        return Icons.fitness_center;
      case 'resistance bands':
      case 'resistance band':
        return Icons.all_inclusive;
      case 'yoga mat':
        return Icons.self_improvement;
      case 'pull-up bar':
      case 'pull up bar':
        return Icons.sports_gymnastics;
      case 'kettlebell':
        return Icons.sports_handball;
      case 'jump rope':
        return Icons.loop;
      case 'stability ball':
      case 'exercise ball':
        return Icons.circle_outlined;
      case 'treadmill':
        return Icons.directions_run;
      case 'exercise bike':
      case 'stationary bike':
        return Icons.pedal_bike;
      case 'barbell':
        return Icons.fitness_center;
      case 'bench':
        return Icons.weekend;
      default:
        return Icons.fitness_center;
    }
  }
}
