import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../../../shared/widgets/tekto_mark.dart';
import '../domain/onboarding_controller.dart';

/// First screen for signed-out users (FR-043, T125): the loaded bar, the value promise, the language,
/// then sign-in. The only onboarding screen shown before sign-in; works with no network.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    return Theme(
      data: AppTheme.dark, // the photo is dark in both modes
      child: LightStatusBar(
          child: Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          const Positioned.fill(child: LookPhoto('bar-tall', alignment: Alignment(0, .6))),
          // With very large text the words reach the bright part of the picture.
          Shade(
              stops: const [0, .16, .5, .74, 1],
              shade: largeText(context) ? const [.6, .5, .8, 1, 1] : const [.5, 0, 0, .9, 1]),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Builder(
                builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    TekChip(
                      key: const ValueKey('welcome-language'),
                      label: fr ? 'Français' : 'English',
                      semanticLabel: l.welcomeLanguage,
                      icon: TekIcons.globe,
                      fontSize: 15,
                      selected: false,
                      onPhoto: true,
                      onTap: () => _pickLanguage(context, ref, fr ? 'fr' : 'en'),
                    ),
                    const Spacer(),
                    const TektoBrand(),
                  ]),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        reverse: true,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                StackedTitle(l.welcomeTitle),
                                const SizedBox(height: 18),
                                Text(l.welcomeBody, style: context.t.bodyLarge!.copyWith(fontSize: 17)),
                                const SizedBox(height: 18),
                              ]),
                        ),
                      ),
                    ),
                  ),
                  MainButton(label: l.welcomeGetStarted, chevrons: true, onPressed: () => context.go('/auth')),
                  const SizedBox(height: 6),
                  TextButton(
                      onPressed: () => context.go('/auth'),
                      child: Text(l.welcomeHaveAccount, style: const TextStyle(fontSize: 16))),
                ]),
              ),
            ),
          ),
        ]),
      )),
    );
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref, String current) async {
    final code = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SheetFrame(
        title: AppLocalizations.of(context).settingsLanguage,
        child: Column(children: [
          for (final (code, name) in const [('en', 'English'), ('fr', 'Français')])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TekOption(title: name, selected: code == current, onTap: () => Navigator.pop(context, code)),
            ),
        ]),
      ),
    );
    if (code == null) return;
    ref.read(onboardingControllerProvider.notifier).setLanguage(code);
    ref.read(appLocaleProvider.notifier).set(code);
  }
}
