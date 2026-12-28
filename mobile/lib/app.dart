import 'dart:async';

import 'features/settings/domain/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/di/providers.dart';
import 'core/l10n/gen/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance.dart';
import 'features/auth/data/auth_service.dart';
import 'features/workout/domain/workout_providers.dart';
import 'shared/services/sync/history_backfill_service.dart';

class TektoApp extends ConsumerWidget {
  const TektoApp({super.key});

  static Future<void> _syncProfile(WidgetRef ref, String userId) async {
    try {
      final settings = ref.read(settingsServiceProvider);
      await settings?.applySavedLanguage(); // what the device already has, at once
      await ref.read(profileSyncServiceProvider).pull(userId);
      ref.invalidate(userPrefsProvider);
      await settings?.applySavedLanguage();
      await settings?.syncTimezone();
    } on Object {
      // Offline or signed out meanwhile: runs again at the next sign-in or launch.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    // Keep RevenueCat's customer ID equal to the Supabase user ID (contracts/ai-services.md §4).
    ref.listen(authStateProvider, (_, next) {
      final revenueCat = ref.read(revenueCatServiceProvider);
      final user = next.value;
      if (user != null) {
        revenueCat.identify(user.id);
        // Fresh install: download past workouts, records and body weight (T127). Never blocks
        // the UI; offline it does nothing and runs again on the next sign-in or launch.
        unawaited(
            HistoryBackfillService(db: ref.read(appDatabaseProvider), api: ref.read(dioClientProvider)).run(user.id));
        // The saved language survives restarts (FR-033); the training week follows the device
        // zone (FR-026). Both read and write the device profile; neither blocks the UI.
        unawaited(_syncProfile(ref, user.id));
      } else if (next.hasValue) {
        revenueCat.reset();
      }
    });

    return MaterialApp.router(
      title: 'Tekto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(appearanceProvider),
      // The clock and battery follow the app's mode, which may differ from the phone's.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: child!,
      ),
      locale: ref.watch(appLocaleProvider),
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('fr'),
      ],
    );
  }
}
