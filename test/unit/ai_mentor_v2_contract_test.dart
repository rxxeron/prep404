import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/ai_mentor_repository.dart';

void main() {
  group('AiMentorRepository v2 models & handover contract', () {
    test('AiChatSessionItem parses v2 conversationId and preview', () {
      final created = AiChatSessionItem.fromJson({
        'conversationId': 'conv-123',
        'persona': 'bhaiya_mentor',
      });
      expect(created.id, 'conv-123');
      expect(created.title, 'Chat with Bhaiya');
      expect(created.contextType, 'bhaiya_mentor');

      final listed = AiChatSessionItem.fromJson({
        'id': 'conv-456',
        'persona': 'tutor',
        'messages': 4,
        'preview': {'role': 'assistant', 'text': 'Check Newton second law'},
      });
      expect(listed.id, 'conv-456');
      expect(listed.title, 'Check Newton second law');
      expect(listed.messageCount, 4);
    });

    test('AiChatMessageItem parses v2 body and reply fields', () {
      final msg = AiChatMessageItem.fromJson({
        'id': 42,
        'role': 'assistant',
        'body': 'Start with \$F = ma\$',
        'model': 'prep404-gemma4-e4b',
        'latency_ms': 320,
      });
      expect(msg.id, '42');
      expect(msg.content, 'Start with \$F = ma\$');
      expect(msg.modelUsed, 'prep404-gemma4-e4b');
      expect(msg.latencyMs, 320);
    });

    test('AiHandoverSuggestion parses human mentor and support escalations', () {
      final handover = AiHandoverSuggestion.fromJson({
        'recommended': true,
        'reason': 'explicit_human_request',
        'priority': 'high',
        'targetRoute': '/mentors',
        'prefillSummary': 'Learner requested a human mentor',
      });
      expect(handover.recommended, isTrue);
      expect(handover.reason, 'explicit_human_request');
      expect(handover.priority, 'high');
      expect(handover.targetRoute, '/mentors');
      expect(handover.prefillSummary, contains('human mentor'));
    });
  });
}
