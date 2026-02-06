import 'package:flutter_test/flutter_test.dart';
import 'package:fitness_app/services/chat_service.dart';

void main(){
  group('ChatService Tests', () {
    late ChatService chatService;

    setUp(() {
      chatService = ChatService();
    });

    test('Initial messages list should be empty', () {
      expect(chatService.messages, isEmpty);
    });

    test('Adding a user message should store it correctly', () {
      chatService.addMessage('Hello, AI!', isUser: true);

      expect(chatService.messages.length, 1);
      expect(chatService.messages.first.content, 'Hello, AI!');
      expect(chatService.messages.first.isUser, true);
    });

    test('Adding an AI message should store it correctly', () {
      chatService.addMessage('Hello, User!', isUser: false);

      expect(chatService.messages.length, 1);
      expect(chatService.messages.first.content, 'Hello, User!');
      expect(chatService.messages.first.isUser, false);
    });

    test('Adding a user message should trigger AI response', () async {
      chatService.addMessage('Tell me about workouts.', isUser: true);

      // Wait for the AI response to be generated
      await Future.delayed(const Duration(milliseconds: 1000));

      expect(chatService.messages.length, 2);
      expect(chatService.messages.last.isUser, false);
      expect(chatService.messages.last.content,
          contains('workout')); // Check if response is relevant
    });
  });
}