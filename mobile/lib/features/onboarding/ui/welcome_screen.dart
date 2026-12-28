import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/bundled_clip.dart';
import '../../../shared/widgets/tek.dart';
import '../../../shared/widgets/tekto_mark.dart';
import '../domain/onboarding_controller.dart';

/// First screen for signed-out users (FR-043, T125): a short bundled clip, the value promise,
/// the language, then sign-in. The only onboarding screen shown before sign-in; works with no
/// network.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _caption = ValueNotifier('');

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    return Theme(
      data: AppTheme.dark, // white text over the photo in both modes
      child: LightStatusBar(
          child: Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          WelcomeVideo(onCaption: (text) => _caption.value = text),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Builder(
                builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const TektoMark(size: 28),
                    const SizedBox(width: 8),
                    Expanded(child: Text('tekto', style: context.t.headlineSmall)),
                    Semantics(
                      button: true,
                      label: l.welcomeLanguage,
                      excludeSemantics: true,
                      child: TextButton.icon(
                        key: const ValueKey('welcome-language'),
                        style: TextButton.styleFrom(
                            backgroundColor: const Color(0xA80D0B0A),
                            padding: const EdgeInsets.symmetric(horizontal: 14)),
                        onPressed: () => _pickLanguage(context, ref, fr ? 'fr' : 'en'),
                        icon: const Icon(CupertinoIcons.globe, size: 18),
                        label: Text(fr ? 'Français' : 'English'),
                      ),
                    ),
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
                                // The clip's caption, on its own line above the title.
                                ValueListenableBuilder(
                                  valueListenable: _caption,
                                  builder: (context, text, _) => text.isEmpty
                                      ? const SizedBox.shrink()
                                      : Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child:
                                              Text(text, style: context.t.titleMedium!.copyWith(color: context.c.tint)),
                                        ),
                                ),
                                Semantics(header: true, child: Text(l.welcomeTitle, style: context.t.displayLarge)),
                                const SizedBox(height: 12),
                                Text(l.welcomeBody, style: context.t.bodyLarge),
                                const SizedBox(height: 20),
                              ]),
                        ),
                      ),
                    ),
                  ),
                  ElevatedButton(onPressed: () => context.go('/auth'), child: Text(l.welcomeGetStarted)),
                  const SizedBox(height: 6),
                  TextButton(onPressed: () => context.go('/auth'), child: Text(l.welcomeHaveAccount)),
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

/// Muted, looping welcome clip bundled with the app, with captions in the app language.
/// The screen shows the caption above its title, so the two never overlap.
class WelcomeVideo extends StatelessWidget {
  const WelcomeVideo({super.key, required this.onCaption});
  final ValueChanged<String> onCaption;

  static const asset = 'assets/video/welcome.mp4';
  static String captionsAsset(String language) => 'assets/video/welcome_$language.vtt';

  @override
  Widget build(BuildContext context) => BundledClip(
        asset: asset,
        captionsAsset: captionsAsset,
        // The same person as in the clip, so nothing jumps when it starts.
        placeholder: Image.asset('assets/images/hero-story-1.jpg',
            fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF0D0B0A))),
        onCaption: onCaption,
        // Fades the bottom into the background so the copy stays readable over any frame.
        scrim: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x000D0B0A), Color(0xF20D0B0A)],
              stops: [0.35, 0.85],
            ),
          ),
        ),
      );
}
