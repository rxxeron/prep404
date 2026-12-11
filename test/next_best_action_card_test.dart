import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/features/dashboard/presentation/widgets/next_best_action_card.dart';

void main() {
  test('review time estimate rounds up to whole minutes', () {
    expect(NextBestActionCard.estimateMinutes(0), 0);
    expect(NextBestActionCard.estimateMinutes(1), 1);
    expect(NextBestActionCard.estimateMinutes(3), 1);
    expect(NextBestActionCard.estimateMinutes(4), 2);
    expect(NextBestActionCard.estimateMinutes(18), 6);
  });
}
