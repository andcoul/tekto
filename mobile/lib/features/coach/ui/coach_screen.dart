import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/coach/domain/coach_provider.dart';
import 'package:tekto/features/coach/ui/past_chats_sheet.dart';
import 'package:tekto/features/coach/ui/plan_change_pending_card.dart';
import 'package:tekto/features/coach/ui/widgets/coach_reply.dart';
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
  ScrollController? _scroll;

  /// Shows the newest message. The list only estimates its length until the end is built, so a
  /// long chat takes a few frames to settle.
  void _toEnd([int tries = 8]) => WidgetsBinding.instance.addPostFrameCallback((_) {
        final scroll = _scroll;
        if (!mounted || scroll == null || !scroll.hasClients) return;
        final end = scroll.position.maxScrollExtent;
        if (tries == 0 || (scroll.offset - end).abs() < 1) return;
        scroll.jumpTo(end);
        _toEnd(tries - 1);
      });

  Future<void> _pastChats() async {
    final id = await showPastChats(context);
    if (id == null || !mounted) return;
    await ref.read(coachControllerProvider.notifier).openChat(id);
    if (mounted) _toEnd();
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      final coach = ref.read(coachControllerProvider.notifier);
      unawaited(coach.refreshQuota());
      await coach.open();
      if (mounted && ref.read(coachControllerProvider).messages.isNotEmpty) _toEnd();
    });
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
      // A new question comes into view; the reply then grows below it.
      if (next.messages.length > (previous?.messages.length ?? 0)) _toEnd();
    });

    final unavailable = coachState.status == CoachStatus.error && coachState.errorMessage != 'QUOTA_EXCEEDED';

    final busy = coachState.status == CoachStatus.loading;

    // In the scrolling part, so the message box keeps its room when the keyboard is open.
    final starters = coachState.messages.isEmpty && !unavailable;

    final sheet = DraggableScrollableSheet(
      initialChildSize: widget.page ? 1 : 0.92,
      minChildSize: widget.page ? 1 : 0.3,
      maxChildSize: widget.page ? 1 : 0.95,
      expand: false,
      builder: (context, scrollController) {
        _scroll = scrollController;
        return ChatTapArea(
            child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, widget.page ? 12 : 0, 12, 8),
            child: Row(children: [
              const ExcludeSemantics(child: IconBadge(CupertinoIcons.chat_bubble_fill, size: 40)),
              const SizedBox(width: 12),
              Expanded(child: Semantics(header: true, child: Text(l.coachTitle, style: context.t.headlineSmall))),
              RoundButton(
                  icon: CupertinoIcons.clock,
                  color: Colors.transparent,
                  label: l.coachPastChats,
                  onPressed: busy ? null : _pastChats),
              const SizedBox(width: 8),
              RoundButton(
                  icon: CupertinoIcons.square_pencil,
                  color: Colors.transparent,
                  label: l.coachNewChat,
                  onPressed: busy || coachState.messages.isEmpty
                      ? null
                      : () => ref.read(coachControllerProvider.notifier).newChat()),
              const SizedBox(width: 8),
              RoundButton(
                  icon: CupertinoIcons.xmark,
                  iconSize: 17,
                  label: l.closeLabel,
                  onPressed: () =>
                      widget.page && !Navigator.canPop(context) ? context.go('/home') : Navigator.pop(context)),
            ]),
          ),
          if (!isPro && coachState.quotaRemaining != null)
            Container(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                  coachState.quotaRemaining! > 0
                      ? l.coachQuotaRemaining(coachState.quotaRemaining!)
                      : l.coachQuotaExhausted,
                  style: context.t.bodyMedium),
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
        ]));
      },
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
        if (isUser)
          ChatBubble(mine: true, child: Text(message.content))
        else
          // While the first words are on their way, a plain ellipsis — never a spinner.
          CoachReply(message.content.isEmpty && streaming ? '…' : message.content),
        if (!isUser && !streaming && message.planChangeProposed != null) PlanChangePendingCard(message: message),
        if (!isUser && !streaming)
          MessageRatingWidget(messageId: message.id, initialRating: message.satisfactionRating),
      ],
    );
  }
}
