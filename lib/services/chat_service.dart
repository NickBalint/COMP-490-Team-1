import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class ChatService extends ChangeNotifier {
  final List<ChatMessage> _messages = [];
  
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  // Placeholder AI responses
  static final List<String> _aiResponses = [
    "Great question! Based on your fitness goals, I'd recommend starting with compound exercises like squats and deadlifts. They work multiple muscle groups efficiently.",
    "For optimal results, aim to work out 3-4 times per week with rest days in between. Recovery is just as important as the workout itself!",
    "Nutrition plays a huge role in fitness. Try to eat protein within 30 minutes after your workout to help muscle recovery.",
    "I noticed you've been consistent with your workouts! Keep up the great work. Consistency is the key to long-term success.",
    "If you're feeling tired, it might be worth taking an extra rest day. Overtraining can actually slow down your progress.",
    "For weight loss, a combination of strength training and cardio works best. Don't skip the weights - muscle burns more calories at rest!",
    "Hydration is crucial! Aim for at least 8 glasses of water per day, more if you're exercising intensely.",
    "Would you like me to adjust your workout plan? I can make it more challenging or add variety based on your feedback.",
    "Remember to warm up before each workout and cool down after. This helps prevent injuries and improves flexibility.",
    "Your progress this week has been impressive! You're 20% ahead of your weekly goal.",
  ];

  void addMessage(String content, {bool isUser = true}) {
    final message = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      isUser: isUser,
      timestamp: DateTime.now(),
    );
    _messages.add(message);
    notifyListeners();

    // If user message, generate AI response after delay
    if (isUser) {
      Future.delayed(const Duration(milliseconds: 800), () {
        _generateAIResponse(content);
      });
    }
  }

  void _generateAIResponse(String userMessage) {
    String response;
    
    // Simple keyword matching for more relevant responses
    final lowerMessage = userMessage.toLowerCase();
    
    if (lowerMessage.contains('workout') || lowerMessage.contains('exercise')) {
      response = "I'd be happy to help with your workout! Based on your current fitness level, I recommend mixing cardio and strength training. Would you like me to create a custom routine?";
    } else if (lowerMessage.contains('diet') || lowerMessage.contains('food') || lowerMessage.contains('eat') || lowerMessage.contains('meal')) {
      response = "Nutrition is crucial for your fitness journey! A balanced diet with lean proteins, complex carbs, and healthy fats will fuel your workouts. Want me to suggest a meal plan?";
    } else if (lowerMessage.contains('tired') || lowerMessage.contains('rest') || lowerMessage.contains('recovery')) {
      response = "Rest is essential for muscle recovery and growth. Make sure you're getting 7-9 hours of sleep and taking at least one full rest day per week. Listen to your body!";
    } else if (lowerMessage.contains('weight') || lowerMessage.contains('lose') || lowerMessage.contains('gain')) {
      response = "Your weight goals are achievable with the right plan! Remember, sustainable changes come from consistent habits. Let's focus on building healthy routines together.";
    } else if (lowerMessage.contains('hello') || lowerMessage.contains('hi') || lowerMessage.contains('hey')) {
      response = "Hey there! 👋 I'm your AI fitness assistant. I can help you with workout plans, nutrition advice, tracking progress, and staying motivated. What would you like to work on today?";
    } else if (lowerMessage.contains('thanks') || lowerMessage.contains('thank you')) {
      response = "You're welcome! Remember, I'm here to support you on your fitness journey. Keep pushing towards your goals! 💪";
    } else {
      // Random response from pool
      response = _aiResponses[Random().nextInt(_aiResponses.length)];
    }

    addMessage(response, isUser: false);
  }

  void clearMessages() {
    _messages.clear();
    notifyListeners();
  }
}
