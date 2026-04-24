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
        return Icons.cable;
      case 'yoga mat':
        return Icons.self_improvement;
      case 'pull-up bar':
      case 'pull up bar':
        return Icons.linear_scale;
      case 'kettlebell':
        return Icons.monitor_weight;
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
        return Icons.horizontal_rule;
      case 'bench':
        return Icons.event_seat;
      case 'cable machine':
        return Icons.settings_input_hdmi;
      case 'rowing machine':
        return Icons.rowing;
      case 'medicine ball':
        return Icons.sports_basketball;
      case 'battle ropes':
        return Icons.waves;
      case 'foam roller':
        return Icons.view_stream;
      default:
        return Icons.fitness_center;
    }
  }
}
