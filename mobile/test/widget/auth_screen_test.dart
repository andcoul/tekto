// T101 — FR-005 sign-in options.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/auth/data/auth_service.dart';
import 'package:tekto/features/auth/ui/auth_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthResponse;

void main() {
  testWidgets('offers Apple, Google and email sign-in, and no guest mode', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: AuthScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Apple'), findsOneWidget);
    expect(find.textContaining('Google'), findsOneWidget);
    expect(find.textContaining(RegExp('email', caseSensitive: false)), findsWidgets);
    expect(find.textContaining(RegExp('guest|invité', caseSensitive: false)), findsNothing);
  });

  testWidgets('email path offers both sign in and account creation', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: AuthScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2), reason: 'email + password');
    expect(find.bySemanticsLabel('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Sign in'), findsOneWidget);
    await tester.ensureVisible(find.text('New to Tekto? Create an account'));
    await tester.tap(find.text('New to Tekto? Create an account'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Create your account'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Create account'), findsOneWidget);
  });

  testWidgets('when the address must be confirmed first, sign-up says so and offers sign-in', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [authServiceProvider.overrideWithValue(_ConfirmFirst())],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AuthScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with email'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('New to Tekto? Create an account'));
    await tester.tap(find.text('New to Tekto? Create an account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'a@example.test');
    await tester.enterText(find.byType(TextField).last, 'long-enough');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.textContaining('We sent a link to a@example.test'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Sign in'), findsOneWidget);
  });
}

class _ConfirmFirst implements AuthService {
  @override
  Future<AuthResponse> signUp(String email, String password) async => AuthResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
