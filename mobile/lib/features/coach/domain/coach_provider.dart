import 'package:dio/dio.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/features/coach/data/coach_conversation_repository.dart';
import 'package:tekto/features/coach/data/coach_message_repository.dart';
import 'package:tekto/features/coach/domain/coach_quota_service.dart';
import 'package:tekto/features/plan/domain/plan_provider.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/shared/services/api/supabase_client.dart' show ApiStatusException;
import 'package:tekto/shared/models/coach_model.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum CoachStatus { idle, loading, error }

class CoachState {
  const CoachState({
    required this.messages,
    this.status = CoachStatus.idle,
    this.errorMessage,
    this.conversationId,
    this.rejectedChangeIds = const {},
    this.quotaRemaining,
  });

  final List<CoachMessageModel> messages;
  final CoachStatus status;
  final String? errorMessage;
  final String? conversationId;

  /// Messages whose proposed plan change the user dismissed ("No thanks"). Local only:
  /// a dismissed change is simply never confirmed on the server.
  final Set<String> rejectedChangeIds;

  /// Free questions left this ISO week, from the last reply; null for Pro or before a reply.
  final int? quotaRemaining;

  CoachState copyWith({
    List<CoachMessageModel>? messages,
    CoachStatus? status,
    String? errorMessage,
    String? conversationId,
    Set<String>? rejectedChangeIds,
    int? quotaRemaining,
  }) =>
      CoachState(
        messages: messages ?? this.messages,
        status: status ?? this.status,
        errorMessage: errorMessage,
        conversationId: conversationId ?? this.conversationId,
        rejectedChangeIds: rejectedChangeIds ?? this.rejectedChangeIds,
        quotaRemaining: quotaRemaining ?? this.quotaRemaining,
      );
}

// ---------------------------------------------------------------------------
// Controller
// ---------------------------------------------------------------------------

class CoachController extends Notifier<CoachState> {
  /// Starts empty again when another account signs in.
  @override
  CoachState build() {
    ref.watch(currentUserIdProvider);
    _startedNew = null;
    return const CoachState(messages: []);
  }

  /// The day the user last chose "New chat": opening the coach again keeps it empty that day.
  DateTime? _startedNew;
  Future<void>? _opening;

  /// Called when the coach is shown (FR-016): continues today's chat, or starts clean on a new day.
  Future<void> open() => _opening ??= _open().whenComplete(() => _opening = null);

  Future<void> _open() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || state.status == CoachStatus.loading) return;
    await _conversationRepo.removeExpired(userId);
    final now = ref.read(clockProvider)();
    if (_startedNew != null && DateUtils.isSameDay(_startedNew, now)) return;
    final today = await _conversationRepo.todaysChat(userId);
    if (today == null) {
      _show(null, const []);
    } else if (today != state.conversationId) {
      _show(today, await _messageRepo.messagesOf(today));
    }
  }

  void _show(String? conversationId, List<CoachMessageModel> messages) => state = CoachState(
        messages: messages,
        conversationId: conversationId,
        rejectedChangeIds: state.rejectedChangeIds,
        quotaRemaining: state.quotaRemaining,
      );

  /// Leaves the current chat in the past chats and starts an empty one. Not while a reply streams.
  void newChat() {
    if (state.status == CoachStatus.loading) return;
    _startedNew = ref.read(clockProvider)();
    _show(null, const []);
  }

  /// Reopens a past chat; the next question continues it.
  Future<void> openChat(String conversationId) async {
    if (state.status == CoachStatus.loading) return;
    final messages = await _messageRepo.messagesOf(conversationId);
    _startedNew = null;
    _show(conversationId, messages);
  }

  Future<void> deleteChat(String conversationId) async {
    if (state.status == CoachStatus.loading) return;
    await _conversationRepo.delete(conversationId);
    if (state.conversationId == conversationId) newChat();
  }

  CoachConversationRepository get _conversationRepo => ref.read(coachConversationRepositoryProvider);
  CoachMessageRepository get _messageRepo => ref.read(coachMessageRepositoryProvider);
  CoachQuotaService get _quotaService => ref.read(coachQuotaServiceProvider);

  bool get _isPro => ref.read(entitlementProvider).value?.isPro ?? false;

  /// Loads the free questions left this ISO week from the local count (shown on open).
  Future<void> refreshQuota() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || _isPro) return;
    final remaining = await _quotaService.questionsRemaining(userId, isPro: false);
    if (remaining != null)
      state = state.copyWith(status: state.status, errorMessage: state.errorMessage, quotaRemaining: remaining);
  }

  /// Sends a message to the AI coach.
  ///
  /// [screenContext], [exerciseSlug] and [sessionId] describe where the question was asked
  /// (FR-016); the coach button of each screen passes them (coach_launcher.dart).
  Future<void> sendMessage(String text, {String? screenContext, String? exerciseSlug, String? sessionId}) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      state = state.copyWith(status: CoachStatus.error, errorMessage: 'NOT_SIGNED_IN');
      return;
    }

    final canSend = await _quotaService.canSendMessage(userId, isPro: _isPro);
    if (!canSend) {
      state = state.copyWith(status: CoachStatus.error, errorMessage: 'QUOTA_EXCEEDED', quotaRemaining: 0);
      return;
    }

    await _opening;
    final conversationId = state.conversationId ?? (await _conversationRepo.create(userId)).id;
    _startedNew = null;

    final userMsg = await _messageRepo.addMessage(
      conversationId: conversationId,
      role: 'user',
      content: text,
      screenContext: screenContext,
      exerciseSlug: exerciseSlug,
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      status: CoachStatus.loading,
      conversationId: conversationId,
    );

    // The reply is shown while it streams; it is stored only once the server confirms it.
    final draft = CoachMessageModel(
      id: streamingMessageId,
      conversationId: conversationId,
      role: 'assistant',
      content: '',
      planChangeApplied: false,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(messages: [...state.messages, draft]);

    try {
      // contracts/backend-api.md `POST /coach-message` (server-sent events).
      final events = await ref.read(dioClientProvider).postEventStream(
        '/functions/v1/coach-message',
        data: {
          'conversation_id': conversationId,
          'message': text,
          if (screenContext != null)
            'context': {
              'screen': screenContext,
              if (exerciseSlug != null) 'exercise_slug': exerciseSlug,
              if (sessionId != null) 'session_id': sessionId,
            },
        },
      );

      final buffer = StringBuffer();
      var finished = false;
      await for (final event in events) {
        switch (event.event) {
          case 'text':
            buffer.write(event.data['text'] as String? ?? '');
            _replaceDraft(draft.copyWith(content: buffer.toString()));
          case 'done':
            finished = true;
            final planChange = event.data['plan_change_proposed'];
            final quotaRemaining = (event.data['quota_remaining'] as num?)?.toInt();
            final saved = await _messageRepo.addMessage(
              id: event.data['message_id'] as String?,
              conversationId: conversationId,
              role: 'assistant',
              content: buffer.toString(),
              planChangeProposed: planChange is Map ? Map<String, dynamic>.from(planChange) : null,
            );
            await _quotaService.recordReply(userId, statusCode: 200, quotaRemaining: quotaRemaining);
            state = state.copyWith(
              messages: [for (final m in state.messages) m.id == streamingMessageId ? saved : m],
              status: CoachStatus.idle,
              quotaRemaining: quotaRemaining,
            );
          case 'error':
            finished = true;
            _failStream(event.data['error'] as String? ?? 'AI_UNAVAILABLE');
        }
      }
      // The connection closed before the server finished: same as an unavailable coach.
      if (!finished) _failStream('AI_UNAVAILABLE');
    } on ApiStatusException catch (e) {
      await _quotaService.recordReply(userId, statusCode: e.statusCode);
      final code = e.code ?? _codeForStatus(e.statusCode);
      if (code == 'QUOTA_EXCEEDED') {
        // Not answered: drop the question (the screen keeps it in the input to re-send later).
        await _messageRepo.removeMessage(userMsg.id);
        state = state.copyWith(
          messages: [
            for (final m in state.messages)
              if (m.id != userMsg.id) m
          ],
          quotaRemaining: 0,
        );
      }
      _failStream(code);
    } on DioException {
      _failStream('NETWORK_ERROR');
    } catch (e) {
      _failStream(e.toString());
    }
  }

  /// Id of the assistant bubble while its text is streaming in.
  static const streamingMessageId = 'streaming';

  void _replaceDraft(CoachMessageModel draft) {
    state = state.copyWith(messages: [for (final m in state.messages) m.id == streamingMessageId ? draft : m]);
  }

  /// Drops the partial reply (never shown as an answer) and reports [code].
  void _failStream(String code) {
    state = state.copyWith(
      messages: [
        for (final m in state.messages)
          if (m.id != streamingMessageId) m
      ],
      status: CoachStatus.error,
      errorMessage: code,
    );
  }

  static String _codeForStatus(int status) => switch (status) {
        429 => 'QUOTA_EXCEEDED',
        503 => 'AI_UNAVAILABLE',
        _ => 'NETWORK_ERROR',
      };

  /// Applies a coach-proposed plan change once the user taps "Apply change" (FR-018), then
  /// refreshes the cached plan so the workout and plan screens show the change.
  Future<void> confirmChange(String messageId) async {
    try {
      await ref.read(dioClientProvider).post<void>(
        '/functions/v1/coach-confirm-change',
        data: {'message_id': messageId, 'confirmed': true},
      );
      await _messageRepo.markPlanChangeApplied(messageId);
      state = state.copyWith(
        messages: [
          for (final m in state.messages) m.id == messageId ? m.copyWith(planChangeApplied: true) : m,
        ],
      );
    } catch (e) {
      state = state.copyWith(status: CoachStatus.error, errorMessage: e.toString());
      return;
    }
    final userId = ref.read(currentUserIdProvider);
    if (userId != null) {
      try {
        await ref.read(planRepositoryProvider).refreshActivePlan(userId);
      } on Object {
        // Applied on the server; the cache catches up on the next refresh.
      }
    }
  }

  /// Dismisses a proposed plan change. The card goes away at once; the rejection is recorded on
  /// the server (contract: `confirmed: false`) when online, and simply stays unapplied otherwise.
  Future<void> rejectChange(String messageId) async {
    state = state.copyWith(rejectedChangeIds: {...state.rejectedChangeIds, messageId});
    try {
      await ref.read(dioClientProvider).post<void>(
        '/functions/v1/coach-confirm-change',
        data: {'message_id': messageId, 'confirmed': false},
      );
    } on Object {
      // Offline or already handled: nothing was applied, so there is nothing to undo.
    }
  }
}

/// Past chats, newest first.
final coachChatsProvider = StreamProvider.autoDispose<List<CoachChat>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  return userId == null ? Stream.value(const []) : ref.watch(coachConversationRepositoryProvider).watchChats(userId);
});

final coachControllerProvider = NotifierProvider<CoachController, CoachState>(CoachController.new);
