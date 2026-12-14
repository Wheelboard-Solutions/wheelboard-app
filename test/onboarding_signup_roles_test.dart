import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wheelboard/core/localization/localization_service.dart';
import 'package:wheelboard/screens/auth/onboarding_screen.dart';

// Signup is identical on iOS and Android. Only paid plans differ
// (see paidPlansAvailable), so every role can register on both platforms.
void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('$platform onboarding offers all three signup roles', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      SharedPreferences.setMockInitialValues({});
      Get.put<LocalizationService>(await LocalizationService.init());
      tester.view.physicalSize = const Size(1100, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        Get.reset();
      });
      await tester.pumpWidget(const GetMaterialApp(home: OnboardingScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Professional Driver'), findsOneWidget);
      expect(find.text('Transport Company'), findsOneWidget);
      expect(find.text('Service Provider'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
