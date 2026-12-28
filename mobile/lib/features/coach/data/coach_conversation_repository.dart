import 'package:drift/drift.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:tekto/core/di/providers.dart';
import 'package:tekto/shared/models/coach_model.dart';
import 'package:tekto/shared/services/local_db/daos/coach_dao.dart';
import 'package:tekto/shared/services/local_db/database.dart';
import 'package:tekto/shared/services/sync/sync_queue.dart';

const _uuid = Uuid();

/// One line of the past chats list.
typedef CoachChat = ({String id, String? firstQuestion, DateTime lastMessageAt});

/// Manages coach chats (FR-016): one per day unless the user starts another, kept 90 days.
class CoachConversationRepository {
  const CoachConversationRepository({required CoachDao dao, SyncQueue? queue, DateTime Function() clock = DateTime.now})
      : _dao = dao,
        _queue = queue,
        _clock = clock;

  /// Same period as the server's daily cleanup (migration 021).
  static const keptDays = 90;

  final CoachDao _dao;
  final SyncQueue? _queue;
  final DateTime Function() _clock;

  Future<CoachConversationModel> create(String userId) async {
    final now = _clock();
    final created = CoachConversationModel(id: _uuid.v4(), userId: userId, createdAt: now, updatedAt: now);
    await _dao.createConversation(CoachConversationsCompanion.insert(
      id: created.id,
      userId: userId,
      createdAt: Value(now),
      updatedAt: Value(now),
    ));
    return created;
  }

  /// Chats with at least one message, newest first.
  Stream<List<CoachChat>> watchChats(String userId) => _dao.chats(userId).watch();

  /// The chat last used today (the phone's day), or null: a new day starts a new chat.
  Future<String?> todaysChat(String userId) async {
    final latest = (await _dao.chats(userId).get()).firstOrNull;
    return latest != null && DateUtils.isSameDay(latest.lastMessageAt.toLocal(), _clock().toLocal()) ? latest.id : null;
  }

  /// Deletes a chat here and, once online, on the server (its messages go with it).
  Future<void> delete(String conversationId) async {
    await _dao.deleteConversation(conversationId);
    await _queue?.enqueue(operation: 'delete', tableName: 'coach_conversations', payload: {'id': conversationId});
  }

  /// Removes chats unused for [keptDays] from the phone; the server cleans its own copy.
  Future<void> removeExpired(String userId) async {
    final limit = _clock().subtract(const Duration(days: keptDays));
    for (final chat in await _dao.chats(userId).get()) {
      if (chat.lastMessageAt.isBefore(limit)) await _dao.deleteConversation(chat.id);
    }
  }
}

final coachConversationRepositoryProvider = Provider<CoachConversationRepository>(
  (ref) => CoachConversationRepository(
    dao: CoachDao(ref.watch(appDatabaseProvider)),
    queue: ref.watch(syncQueueProvider),
    clock: ref.watch(clockProvider),
  ),
);
