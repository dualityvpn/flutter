import 'package:duality/core/services/app_review/app_review_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppReviewPolicy', () {
    const policy = AppReviewPolicy();
    final now = DateTime(2026, 10, 12, 12);

    bool shouldPrompt({
      int successfulConnections = 3,
      Duration? sinceFirstSuccessfulConnection = const Duration(days: 2),
      DateTime? lastPromptedAt,
      bool errorThisSession = false,
    }) => policy.shouldPrompt(
      successfulConnections: successfulConnections,
      firstSuccessfulConnectionAt: sinceFirstSuccessfulConnection == null
          ? null
          : now.subtract(sinceFirstSuccessfulConnection),
      lastPromptedAt: lastPromptedAt,
      now: now,
      errorThisSession: errorThisSession,
    );

    test('prompts on the 3rd successful connection when never prompted', () {
      expect(shouldPrompt(), isTrue);
    });

    test('does not prompt before the 3rd successful connection', () {
      expect(shouldPrompt(successfulConnections: 0), isFalse);
      expect(shouldPrompt(successfulConnections: 2), isFalse);
    });

    test('prompts after more than 3 successful connections', () {
      expect(shouldPrompt(successfulConnections: 10), isTrue);
    });

    test('does not prompt within 2 days of the first successful connection', () {
      expect(
        shouldPrompt(
          successfulConnections: 10,
          sinceFirstSuccessfulConnection: const Duration(days: 1, hours: 23, minutes: 59),
        ),
        isFalse,
      );
    });

    test('does not prompt when the first successful connection is unknown', () {
      expect(shouldPrompt(successfulConnections: 10, sinceFirstSuccessfulConnection: null), isFalse);
    });

    test('does not prompt when a connection error occurred this session', () {
      expect(shouldPrompt(successfulConnections: 10, errorThisSession: true), isFalse);
    });

    test('does not prompt within 90 days of the previous request', () {
      expect(
        shouldPrompt(
          successfulConnections: 10,
          lastPromptedAt: now.subtract(const Duration(days: 89, hours: 23)),
        ),
        isFalse,
      );
    });

    test('prompts again once 90 days have passed since the previous request', () {
      expect(
        shouldPrompt(
          successfulConnections: 10,
          lastPromptedAt: now.subtract(const Duration(days: 90)),
        ),
        isTrue,
      );
    });
  });
}
