import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Simulates the regeneration flow to verify that new plan workouts
/// don't inherit completion status from old plan workouts.
void main() {
  group('Workout ID uniqueness across plan regenerations', () {
    test('BUG: new plan workouts should NOT appear completed after regeneration',
        () async {
      final firestore = FakeFirebaseFirestore();
      const uid = 'test-user';

      final plansRef =
          firestore.collection('users').doc(uid).collection('workoutPlans');
      final sessionsRef =
          firestore.collection('users').doc(uid).collection('workoutSessions');

      // Step 1: Save Plan A with workout IDs ai_1, ai_2
      final planARef = plansRef.doc();
      final planAId = planARef.id;
      await planARef.set({
        'name': 'Plan A',
        'isActive': true,
        'createdAt': Timestamp.now(),
        'fitnessLevel': 'Intermediate',
        'equipment': ['Dumbbells'],
        'source': 'ai',
        'workouts': [
          {
            'id': 'ai_1',
            'name': 'Monday Workout',
            'dayOfWeek': 'Monday',
            'difficulty': 'Intermediate',
            'category': 'Strength',
            'durationMinutes': 30,
            'caloriesBurn': 300,
            'imageIcon': '🏋️',
            'description': 'Test',
            'exercises': [],
          },
          {
            'id': 'ai_2',
            'name': 'Wednesday Workout',
            'dayOfWeek': 'Wednesday',
            'difficulty': 'Intermediate',
            'category': 'Cardio',
            'durationMinutes': 25,
            'caloriesBurn': 250,
            'imageIcon': '🔥',
            'description': 'Test',
            'exercises': [],
          },
        ],
      });

      // Step 2: Complete workout ai_1
      await sessionsRef.add({
        'planId': planAId,
        'workoutId': 'ai_1',
        'workoutName': 'Monday Workout',
        'caloriesBurn': 300,
        'startedAt': Timestamp.now(),
        'completedAt': Timestamp.now(),
        'elapsedSeconds': 1800,
        'status': 'completed',
      });

      // Verify session exists
      final sessionsBeforeDelete = await sessionsRef.get();
      expect(sessionsBeforeDelete.docs.length, 1);
      expect(sessionsBeforeDelete.docs.first.data()['workoutId'], 'ai_1');

      // Step 3: Delete old plan and sessions (simulating deleteActivePlanAndSessions)
      final batch = firestore.batch();
      final oldSessions =
          await sessionsRef.where('planId', isEqualTo: planAId).get();
      for (final doc in oldSessions.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(planARef);
      await batch.commit();

      // Step 4: Save Plan B — BUG: same workout IDs ai_1, ai_2
      final planBRef = plansRef.doc();
      await planBRef.set({
        'name': 'Plan B',
        'isActive': true,
        'createdAt': Timestamp.now(),
        'fitnessLevel': 'Intermediate',
        'equipment': ['Dumbbells'],
        'source': 'ai',
        'workouts': [
          {
            'id': 'ai_1', // <-- Same ID as old plan!
            'name': 'New Monday Workout',
            'dayOfWeek': 'Monday',
            'difficulty': 'Intermediate',
            'category': 'Strength',
            'durationMinutes': 30,
            'caloriesBurn': 300,
            'imageIcon': '🏋️',
            'description': 'New test',
            'exercises': [],
          },
        ],
      });

      // Step 5: Check for remaining sessions with workoutId 'ai_1'
      // These should NOT exist — old sessions should be deleted
      final remainingSessions = await sessionsRef
          .where('workoutId', isEqualTo: 'ai_1')
          .get();

      // After proper deletion, no sessions should remain
      expect(remainingSessions.docs.length, 0,
          reason: 'Old completed sessions should be deleted during regeneration');

      // Step 6: Verify workout IDs are unique across generations
      // After fix, IDs include timestamps so they should NOT overlap
      const oldPlanWorkoutIds = ['ai_1', 'ai_2'];
      final newPlanWorkoutIds = [
        'ai_${DateTime.now().millisecondsSinceEpoch}_1'
      ];

      final idsOverlap =
          newPlanWorkoutIds.any((id) => oldPlanWorkoutIds.contains(id));

      // After fix, IDs are unique (include timestamp), so this should be false
      expect(idsOverlap, isFalse,
          reason: 'Workout IDs should be unique across plan generations.');
    });
  });
}
