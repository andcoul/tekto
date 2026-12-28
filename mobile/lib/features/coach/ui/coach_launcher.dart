import 'package:flutter/material.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/coach/ui/coach_screen.dart';
import 'package:tekto/shared/widgets/tek.dart';

/// Opens the AI coach as a slide-up sheet over the current screen (FR-016, T110), with the
/// screen's context so answers can refer to what the user is looking at. The screen stays
/// underneath; closing the sheet returns to it unchanged (a workout keeps running).
Future<void> openCoach(BuildContext context, {required String screen, String? exerciseSlug, String? sessionId}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.c.bg, // the reply's cards stand out on it
    builder: (sheet) => Padding(
      // Keeps the input above the keyboard. Read from the sheet itself: the screen below may not
      // see the keyboard, or hear about it.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
      child: CoachScreen(screenContext: screen, exerciseSlug: exerciseSlug, sessionId: sessionId),
    ),
  );
}

/// The coach entry point placed in the app bar of every primary screen. An app-bar icon never
/// covers a screen's primary action (Constitution VI), including during a live workout.
class CoachButton extends StatelessWidget {
  const CoachButton({super.key, required this.screen, this.exerciseSlug, this.sessionId, this.onPhoto = false});

  /// Screen name sent as `context.screen` (`home`, `plan_overview`, `library`, `exercise_detail`,
  /// `progress`, `settings`, `live_workout`).
  final String screen;
  final String? exerciseSlug;
  final String? sessionId;

  /// Over a photo or clip: a dark round button, like the back button beside it.
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    void open() => openCoach(context, screen: screen, exerciseSlug: exerciseSlug, sessionId: sessionId);
    final label = AppLocalizations.of(context).homeCoach;
    if (onPhoto) {
      return RoundButton(icon: CupertinoIcons.chat_bubble, iconSize: 20, label: label, onPhoto: true, onPressed: open);
    }
    return IconButton(
      icon: const Icon(CupertinoIcons.chat_bubble, size: 22),
      tooltip: label,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      onPressed: open,
    );
  }
}
