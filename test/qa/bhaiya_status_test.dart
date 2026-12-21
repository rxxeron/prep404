import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/ai_mentor_repository.dart';

void main() {
  test('Bhaiya is ready exactly when the server says available', () {
    expect(AiMentorRepository.isFleetAvailable({'available': true}), isTrue);
    expect(AiMentorRepository.isFleetAvailable({'available': false}), isFalse);
    expect(AiMentorRepository.isFleetAvailable(<String, dynamic>{}), isFalse);
    expect(AiMentorRepository.isFleetAvailable(null), isFalse);
  });
}
