import 'package:flutter_test/flutter_test.dart';
import 'package:fitness_app/services/auth_service.dart';

void main() {
  group('Authorize SignUp test', () {
    test('Should return true if sign up is successful', () {
      AuthService auth = AuthService(); // Arrange

      bool success = auth.signUp('parry', '12345'); // Act

      expect(success, true);
    });

    test('Should return false since username already exists', () {
      AuthService auth = AuthService(); // Arrange
      bool success = auth.signUp('parry', '12345');

      bool retrySignUp = auth.signUp('parry', '12345'); // Act

      expect(retrySignUp, false);
    });
  });
}
