// Appearance choice (Constitution VI): System, Light or Dark in Settings, kept on the phone.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/core/theme/appearance.dart';
import 'package:tekto/features/settings/domain/settings_service.dart';
import 'package:tekto/features/settings/ui/settings_screen.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';

void main() {
  const storage = FlutterSecureStorage();

  testWidgets('a choice changes the app at once and is kept', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsServiceProvider.overrideWithValue(null),
        entitlementProvider.overrideWith((ref) => Stream.value(EntitlementState.free)),
      ],
      child: Consumer(
        builder: (_, ref, __) => MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ref.watch(appearanceProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Light'));
    await tester.pumpAndSettle();
    Brightness mode() => Theme.of(tester.element(find.text('Appearance'))).brightness;
    expect(mode(), Brightness.dark, reason: 'the look of the app, on a light phone too');

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(mode(), Brightness.light);
    expect(await loadAppearance(storage), ThemeMode.light, reason: 'the next launch opens light');

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    expect(mode(), Brightness.light, reason: 'the choice wins over the phone');

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(mode(), Brightness.dark);
  });

  test('an unreadable or unknown value opens dark', () async {
    FlutterSecureStorage.setMockInitialValues({'appearance': 'sepia'});
    expect(await loadAppearance(storage), ThemeMode.dark);
    expect(await loadAppearance(const _Broken()), ThemeMode.dark);
  });
}

class _Broken implements FlutterSecureStorage {
  const _Broken();
  @override
  dynamic noSuchMethod(Invocation invocation) => throw PlatformException(code: 'locked');
}
