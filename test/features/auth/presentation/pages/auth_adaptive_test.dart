import 'package:slera/features/auth/presentation/pages/auth_page.dart';
import 'package:slera/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:slera/features/auth/presentation/pages/landing_page.dart';
import 'package:slera/features/auth/presentation/pages/username_setup_page.dart';
import 'package:slera/features/auth/presentation/pages/verification_waiting_page.dart';
import 'package:slera/features/personalization/presentation/pages/onboarding_flow_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('auth and onboarding adaptive helpers', () {
    test('leave compact utility flows fluid', () {
      expect(authUsesBoundedFormForWidth(599), isFalse);
      expect(forgotPasswordUsesBoundedFormForWidth(599), isFalse);
      expect(usernameSetupUsesBoundedFormForWidth(599), isFalse);
      expect(verificationWaitingUsesBoundedCardForWidth(599), isFalse);
      expect(landingUsesBoundedWalkthroughForWidth(599), isFalse);
      expect(onboardingUsesBoundedStepForWidth(599), isFalse);
    });

    test('bound forms and walkthrough content from medium widths upward', () {
      expect(authUsesBoundedFormForWidth(600), isTrue);
      expect(forgotPasswordUsesBoundedFormForWidth(840), isTrue);
      expect(usernameSetupUsesBoundedFormForWidth(840), isTrue);
      expect(verificationWaitingUsesBoundedCardForWidth(1200), isTrue);
      expect(landingUsesBoundedWalkthroughForWidth(1200), isTrue);
      expect(onboardingUsesBoundedStepForWidth(1200), isTrue);
    });
  });
}
