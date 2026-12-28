import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/coach/domain/coach_provider.dart';
import 'package:tekto/features/coach/ui/plan_change_pending_card.dart';
import 'package:tekto/features/coach/ui/widgets/message_rating_widget.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/features/subscription/ui/paywall_screen.dart';
import 'package:tekto/shared/models/coach_model.dart';
import 'package:tekto/shared/widgets/chat.dart';
import 'package:tekto/shared/widgets/pro_gate_widget.dart';
import 'package:tekto/shared/widgets/tek.dart';

/// Slide-up coach panel accessible from any screen (FR-016, T077).
///
/// - The reply appears as it streams in.
/// - `AI_UNAVAILABLE` (or any failed reply) shows an inline message, never a spinner.
/// - `QUOTA_EXCEEDED` opens the coach paywall through [showProPaywall] (a bottom sheet during
///   a workout) and keeps the typed question in the input to re-send after upgrading.
/// - Free users see how many questions they have left this ISO week.
class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen(
      {super.key, this.screenContext, this.exerciseSlug, this.sessionId, this.onShowPaywall, this.page = false});

  /// True when opened by a link (`/coach`): a full screen of its own instead of a sheet.
  final bool page;

  /// The screen the coach was opened from (e.g. `live_workout`, `exercise_detail`).
  final String? screenContext;

  /// The exercise and session in view, when there is one (FR-016).
  final String? exerciseSlug;
  final String? sessionId;

  /// Opens the full-screen paywall; defaults to `/paywall?feature=coach` (see [showProPaywall]).
  final void Function(PaywallFeature feature)? onShowPaywall;

  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  final _inputController = TextEditingController();
  String _lastQuestion = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(coachControllerProvider.notifier).refreshQuota());
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final coachState = ref.watch(coachControllerProvider);
    final isPro = ref.watch(entitlementProvider).value?.isPro ?? false;

    ref.listen(coachControllerProvider, (previous, next) {
      final quotaHit = next.status == CoachStatus.error && next.errorMessage == 'QUOTA_EXCEEDED';
      final wasQuotaHit = previous?.status == CoachStatus.error && previous?.errorMessage == 'QUOTA_EXCEEDED';
      if (quotaHit && !wasQuotaHit) _onQuotaExceeded();
    });

    final unavailable = coachState.status == CoachStatus.error && coachState.errorMessage != 'QUOTA_EXCEEDED';

    // In the scrolling part, so the message box keeps its room when the keyboard is open.
    final starters = coachState.messages.isEmpty && !unavailable;

    final sheet = DraggableScrollableSheet(
      initialChildSize: widget.page ? 1 : 0.92,
      minChildSize: widget.page ? 1 : 0.3,
      maxChildSize: widget.page ? 1 : 0.95,
      expand: false,
      builder: (context, scrollController) => ChatTapArea(
          child: Column(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20, widget.page ? 12 : 0, 12, 8),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(header: true, child: Text(l.coachTitle, style: context.t.headlineSmall)),
                if (!isPro && coachState.quotaRemaining != null)
                  Text(
                      coachState.quotaRemaining! > 0
                          ? l.coachQuotaRemaining(coachState.quotaRemaining!)
                          : l.coachQuotaExhausted,
                      style: context.t.bodyMedium),
              ]),
            ),
            RoundButton(
                icon: CupertinoIcons.xmark,
                iconSize: 17,
                label: l.closeLabel,
                onPressed: () =>
                    widget.page && !Navigator.canPop(context) ? context.go('/home') : Navigator.pop(context)),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            controller: scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: coachState.messages.length + (unavailable ? 1 : 0) + (starters ? 1 : 0),
            itemBuilder: (context, index) {
              if (starters && index == 0) return _starters(l, coachState);
              if (index == coachState.messages.length) {
                return ChatBubble(mine: false, child: Text(l.coachUnavailable));
              }
              return _MessageBubble(message: coachState.messages[index]);
            },
          ),
        ),
        SafeArea(
          top: false,
          // The sheet (coach_launcher) or the page already ends above the keyboard.
          child: ChatComposer(
            controller: _inputController,
            hint: l.coachInputHint,
            sendLabel: l.coachSend,
            sendKey: const ValueKey('coach-send'),
            onSend: coachState.status == CoachStatus.loading ? null : _send,
          ),
        ),
      ])),
    );
    // On its own page the sheet needs the page background and Material a modal sheet provides.
    return widget.page ? Scaffold(body: SafeArea(child: sheet)) : sheet;
  }

  Widget _starters(AppLocalizations l, CoachState state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (icon, q) in [
            (CupertinoIcons.timer, l.coachStarterShorten),
            (CupertinoIcons.question_circle, l.coachStarterWhy),
            (CupertinoIcons.arrow_down_circle, l.coachStarterLighter),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: EdgeInsets.zero,
                child: TekRow(
                  leading: IconBadge(icon),
                  title: q,
                  onTap: state.status == CoachStatus.loading
                      ? null
                      : () {
                          _inputController.text = q;
                          _send();
                        },
                ),
              ),
            ),
        ],
      );

  void _send() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _lastQuestion = text;
    _inputController.clear();
    ref.read(coachControllerProvider.notifier).sendMessage(
          text,
          screenContext: widget.screenContext,
          exerciseSlug: widget.exerciseSlug,
          sessionId: widget.sessionId,
        );
  }

  void _onQuotaExceeded() {
    if (_inputController.text.isEmpty) _inputController.text = _lastQuestion;
    showProPaywall(context, ref, PaywallFeature.coach, onShowPaywall: widget.onShowPaywall);
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _MessageBubble extends ConsumerWidget {
  const _MessageBubble({required this.message});
  final CoachMessageModel message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUser = message.role == 'user';
    final streaming = message.id == CoachController.streamingMessageId;

    return Column(
      crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        ChatBubble(
          mine: isUser,
          // While the first words are on their way, a plain ellipsis — never a spinner.
          child: Text(message.content.isEmpty && streaming ? '…' : message.content),
        ),
        if (!isUser && !streaming && message.planChangeProposed != null) PlanChangePendingCard(message: message),
        if (!isUser && !streaming)
          MessageRatingWidget(messageId: message.id, initialRating: message.satisfactionRating),
      ],
    );
  }
}
