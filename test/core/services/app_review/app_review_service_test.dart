import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:duality/core/services/app_review/app_review_service.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockInAppReview extends Mock implements InAppReview {}

class MockAppsFlyerService extends Mock implements AppsFlyerService {}

class MockLoggerService extends Mock implements LoggerService {}

void main() {
  group('AppReviewService', () {
    late MockInAppReview mockInAppReview;
    late MockAppsFlyerService mockAppsFlyerService;
    late SharedPreferences prefs;

    const delay = Duration(seconds: 2);

    int daysAgo(int days) => DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;

    Future<AppReviewService> createService(Map<String, Object> storedValues) async {
      SharedPreferences.setMockInitialValues(storedValues);
      prefs = await SharedPreferences.getInstance();
      return AppReviewServiceImpl(
        prefs,
        mockInAppReview,
        mockAppsFlyerService,
        MockLoggerService(),
      );
    }

    Future<void> connect(WidgetTester tester, AppReviewService service) async {
      final Future<void> result = service.onVpnConnected();
      await tester.pump(delay);
      await result;
    }

    setUp(() {
      mockInAppReview = MockInAppReview();
      mockAppsFlyerService = MockAppsFlyerService();

      when(() => mockInAppReview.isAvailable()).thenAnswer((_) async => true);
      when(() => mockInAppReview.requestReview()).thenAnswer((_) async {});
      when(() => mockInAppReview.openStoreListing()).thenAnswer((_) async {});
      when(() => mockAppsFlyerService.trackReviewPromptRequested(any())).thenAnswer((_) async {});
    });

    testWidgets('requests a review on the 3rd successful connection only', (tester) async {
      final service = await createService({
        LocalStorageKeys.appReviewFirstSuccessfulConnectionAt: daysAgo(3),
      });

      await connect(tester, service);
      await connect(tester, service);
      verifyNever(() => mockInAppReview.requestReview());

      await connect(tester, service);
      verify(() => mockInAppReview.requestReview()).called(1);
      verify(() => mockAppsFlyerService.trackReviewPromptRequested(3)).called(1);
      expect(prefs.getInt(LocalStorageKeys.appReviewLastPromptedAt), isNotNull);

      await connect(tester, service);
      verifyNever(() => mockInAppReview.requestReview());
      expect(prefs.getInt(LocalStorageKeys.appReviewSuccessfulConnections), 4);
    });

    testWidgets('remembers the first successful connection and does not request a review within 2 days', (
      tester,
    ) async {
      final service = await createService({LocalStorageKeys.appReviewSuccessfulConnections: 5});

      await connect(tester, service);

      verifyNever(() => mockInAppReview.requestReview());
      expect(prefs.getInt(LocalStorageKeys.appReviewFirstSuccessfulConnectionAt), isNotNull);
      expect(prefs.getInt(LocalStorageKeys.appReviewSuccessfulConnections), 6);
    });

    testWidgets('keeps the first successful connection date', (tester) async {
      final int firstSuccessfulConnectionAt = daysAgo(1);
      final service = await createService({
        LocalStorageKeys.appReviewFirstSuccessfulConnectionAt: firstSuccessfulConnectionAt,
      });

      await connect(tester, service);

      expect(prefs.getInt(LocalStorageKeys.appReviewFirstSuccessfulConnectionAt), firstSuccessfulConnectionAt);
    });

    testWidgets('does not request a review after a connection error in this session', (tester) async {
      final service = await createService({
        LocalStorageKeys.appReviewSuccessfulConnections: 2,
        LocalStorageKeys.appReviewFirstSuccessfulConnectionAt: daysAgo(3),
      });

      service.onVpnConnectionFailed();
      await connect(tester, service);

      verifyNever(() => mockInAppReview.isAvailable());
      verifyNever(() => mockInAppReview.requestReview());
      expect(prefs.getInt(LocalStorageKeys.appReviewSuccessfulConnections), 3);
    });

    testWidgets('does not request a review when in-app review is unavailable', (tester) async {
      when(() => mockInAppReview.isAvailable()).thenAnswer((_) async => false);
      final service = await createService({
        LocalStorageKeys.appReviewSuccessfulConnections: 2,
        LocalStorageKeys.appReviewFirstSuccessfulConnectionAt: daysAgo(3),
      });

      await connect(tester, service);

      verifyNever(() => mockInAppReview.requestReview());
      verifyNever(() => mockAppsFlyerService.trackReviewPromptRequested(any()));
      expect(prefs.getInt(LocalStorageKeys.appReviewLastPromptedAt), isNull);
    });

    testWidgets('does not request a review again within 90 days', (tester) async {
      final service = await createService({
        LocalStorageKeys.appReviewSuccessfulConnections: 10,
        LocalStorageKeys.appReviewFirstSuccessfulConnectionAt: daysAgo(200),
        LocalStorageKeys.appReviewLastPromptedAt: daysAgo(30),
      });

      await connect(tester, service);

      verifyNever(() => mockInAppReview.requestReview());
    });

    testWidgets('a failing store call does not break the connection flow', (tester) async {
      when(() => mockInAppReview.requestReview()).thenThrow(Exception('store unavailable'));
      final service = await createService({
        LocalStorageKeys.appReviewSuccessfulConnections: 2,
        LocalStorageKeys.appReviewFirstSuccessfulConnectionAt: daysAgo(3),
      });

      await connect(tester, service);

      expect(prefs.getInt(LocalStorageKeys.appReviewSuccessfulConnections), 3);
      expect(prefs.getInt(LocalStorageKeys.appReviewLastPromptedAt), isNull);
    });

    test('opens the store listing', () async {
      final service = await createService({});

      await service.openStoreListing();

      verify(() => mockInAppReview.openStoreListing()).called(1);
    });
  });
}
