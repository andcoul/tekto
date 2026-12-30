import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../di/providers.dart';

const _key = 'appearance';

/// The saved choice, read before the first frame so the app never opens in the wrong mode.
/// The design is dark, so that is what someone who never chose sees.
Future<ThemeMode> loadAppearance(FlutterSecureStorage storage) async {
  try {
    final name = await storage.read(key: _key).timeout(const Duration(seconds: 1));
    return ThemeMode.values.asNameMap()[name] ?? ThemeMode.dark;
  } on Object {
    return ThemeMode.dark;
  }
}

/// Set at start-up with [loadAppearance].
final initialAppearanceProvider = Provider<ThemeMode>((_) => ThemeMode.dark);

/// System, light or dark (Constitution VI). It belongs to this phone, not to the account, so it
/// needs no connection and stays after a log-out.
final appearanceProvider = NotifierProvider<AppearanceNotifier, ThemeMode>(AppearanceNotifier.new);

class AppearanceNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(initialAppearanceProvider);

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(secureStorageProvider).write(key: _key, value: mode.name);
  }
}
