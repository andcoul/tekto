// A failed plan request is a network, auth or app error: the server falls back to a template
// when the AI is down (FR-003b), so the screen must not blame the AI.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/onboarding/domain/onboarding_controller.dart';
import 'package:tekto/features/onboarding/ui/plan_generation_screen.dart';

class _FailingApi implements OnboardingApi {
  @override
  Future<void> saveProfile(Map<String, dynamic> profile) async {}
  @override
  Future<GeneratedPlanInfo> generatePlan({bool forceRegenerate = false}) async => throw Exception('offline');
  @override
  Future<String> deviceTimezone() async => 'Europe/Paris';
}

void main() {
  for (final (locale, title) in [
    ('en', "We couldn't create your plan."),
    ('fr', "Nous n'avons pas pu créer votre plan."),
  ]) {
    testWidgets('a failed plan request does not blame the AI ($locale)', (tester) async {
      final container = ProviderContainer(overrides: [onboardingApiProvider.overrideWithValue(_FailingApi())]);
      addTearDown(container.dispose);
      container.read(onboardingControllerProvider.notifier).giveConsent();

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PlanGenerationScreen(),
        ),
      ));
      await container.read(onboardingControllerProvider.notifier).submit();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(title), findsOneWidget);
      expect(find.textContaining(RegExp(r'\b(AI|IA)\b')), findsNothing);
      await tester.pumpWidget(const SizedBox()); // cancels the screen's timeout timer
    });
  }
}
