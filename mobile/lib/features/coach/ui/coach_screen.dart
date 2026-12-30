import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// The coach (FR-016, T077): a page of its own in the tab bar, and a sheet over any other screen.
///
/// - The reply appears as it streams in.
/// - `AI_UNAVAILABLE` (or any failed reply) shows an inline message, never a spinner.
/// - `QUOTA_EXCEEDED` opens the coach paywall through [showProPaywall] (a bottom sheet during
///   a workout) and keeps the typed question in the input to re-send after upgrading.
/// - Free users see how many questions they have left this ISO week.
class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen(
      {super.key,
      this.screenContext,
      this.exerciseSlug,
      this.sessionId,
      this.onShowPaywall,
      this.ask,
      this.page = false});

  /// True for the Coach tab: a page of its own instead of a sheet.
  final bool page;

  /// A question already in the message box, for the user to send.
  final String? ask;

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
  late final _inputController = TextEditingController(text: widget.ask);
  String _lastQuestion = '';

  /// The list's own on the page; the sheet's when it is a sheet.
  late final _pageScroll = ScrollController();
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
    _pageScroll.dispose();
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

    final pastChats = RoundButton(icon: TekIcons.clock, label: l.coachPastChats, onPressed: busy ? null : _pastChats);
    final newChat = RoundButton(
        icon: TekIcons.squarePencil,
        label: l.coachNewChat,
        onPressed:
            busy || coachState.messages.isEmpty ? null : () => ref.read(coachControllerProvider.notifier).newChat());

    Widget chat(ScrollController scroll) => ListView.builder(
          controller: scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          itemCount: coachState.messages.length + (unavailable ? 1 : 0) + (starters ? 1 : 0),
          itemBuilder: (context, index) {
            if (starters && index == 0) return _starters(l, coachState);
            if (index == coachState.messages.length) {
              return ChatBubble(mine: false, child: Text(l.coachUnavailable));
            }
            return _MessageBubble(message: coachState.messages[index]);
          },
        );

    final composer = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!isPro && coachState.quotaRemaining != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: Text(
              coachState.quotaRemaining! > 0
                  ? l.coachQuotaRemaining(coachState.quotaRemaining!)
                  : l.coachQuotaExhausted,
              style: context.t.bodyMedium),
        ),
      ChatComposer(
        controller: _inputController,
        hint: l.coachInputHint,
        sendLabel: l.coachSend,
        sendKey: const ValueKey('coach-send'),
        onSend: coachState.status == CoachStatus.loading ? null : _send,
      ),
    ]);

    if (widget.page) {
      _scroll = _pageScroll;
      return LookPage(
        title: l.navCoach,
        subtitle: l.coachSubtitle,
        action: Row(mainAxisSize: MainAxisSize.min, children: [pastChats, const SizedBox(width: 2), newChat]),
        body: ChatTapArea(
          child: Column(children: [
            Expanded(child: chat(_pageScroll)),
            // The page ends above the keyboard, or above the tab bar.
            SafeArea(top: false, child: composer),
          ]),
        ),
      );
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        _scroll = scrollController;
        return ChatTapArea(
            child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(children: [
              Expanded(child: FitTitle(l.navCoach, size: 48)),
              const SizedBox(width: 12),
              pastChats,
              const SizedBox(width: 2),
              newChat,
              const SizedBox(width: 2),
              RoundButton(
                  icon: TekIcons.xmark, iconSize: 17, label: l.closeLabel, onPressed: () => Navigator.pop(context)),
            ]),
          ),
          Expanded(child: chat(scrollController)),
          // The sheet (coach_launcher) already ends above the keyboard.
          SafeArea(top: false, child: composer),
        ]));
      },
    );
  }

  Widget _starters(AppLocalizations l, CoachState state) => TekGroup(children: [
        for (final q in [l.coachStarterShorten, l.coachStarterWhy, l.coachStarterLighter])
          TekRow(
            title: q,
            onTap: state.status == CoachStatus.loading
                ? null
                : () {
                    _inputController.text = q;
                    _send();
                  },
          ),
      ]);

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
