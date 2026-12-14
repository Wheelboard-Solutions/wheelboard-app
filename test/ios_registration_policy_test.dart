import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wheelboard/core/localization/localization_service.dart';
import 'package:wheelboard/screens/auth/onboarding_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wheelboard/core/auth/auth_service.dart';
import 'package:wheelboard/utils/platform_features.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iOS permits individual signup and blocks organization roles', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(businessRegistrationAvailable, isFalse);
    expect(canRegisterRole('professional'), isTrue);
    for (final role in ['company', 'business', 'admin', 'super_admin']) {
      expect(canRegisterRole(role), isFalse);
    }
  });

  test('Android keeps company and service provider signup', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(businessRegistrationAvailable, isTrue);
    expect(canRegisterRole('company'), isTrue);
    expect(canRegisterRole('business'), isTrue);
  });

  test('iOS business signup stops before network or session changes', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    // Leave ApiClient uninitialised: a network attempt would fail with a
    // late-initialisation error instead of the registration policy exception.
    final auth = AuthService();
    for (final role in ['company', 'business']) {
      await expectLater(
        auth.register(
          email: 'test@example.com',
          password: 'test-password',
          role: role,
        ),
        throwsUnsupportedError,
      );
      expect(auth.isLoading.value, isFalse);
      expect(auth.currentUser.value, isNull);
    }
  });
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('$platform onboarding exposes only allowed signup roles', (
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
      expect(find.text('Log In'), findsOneWidget);
      final businessRoles = platform == TargetPlatform.iOS
          ? findsNothing
          : findsOneWidget;
      expect(find.text('Transport Company'), businessRoles);
      expect(find.text('Service Provider'), businessRoles);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
