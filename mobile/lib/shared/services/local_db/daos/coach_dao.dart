import 'package:drift/drift.dart';

import '../database.dart';

part 'coach_dao.g.dart';

@DriftAccessor(tables: [CoachConversations, CoachMessages, CoachQuotaUsage])
class CoachDao extends DatabaseAccessor<AppDatabase> with _$CoachDaoMixin {
  CoachDao(super.db);

  /// The user's chats that hold a message, newest activity first: id, first question, last message.
  Selectable<({String id, String? firstQuestion, DateTime lastMessageAt})> chats(String userId) => customSelect(
        'SELECT c.id AS id, '
        "(SELECT m.content FROM coach_messages m WHERE m.conversation_id = c.id AND m.role = 'user' "
        'ORDER BY m.created_at, m.rowid LIMIT 1) AS first_question, '
        'MAX(l.created_at) AS last_message_at '
        'FROM coach_conversations c JOIN coach_messages l ON l.conversation_id = c.id '
        'WHERE c.user_id = ? GROUP BY c.id ORDER BY last_message_at DESC, MAX(l.rowid) DESC',
        variables: [Variable.withString(userId)],
        readsFrom: {coachConversations, coachMessages},
      ).map((r) => (
            id: r.read<String>('id'),
            firstQuestion: r.readNullable<String>('first_question'),
            lastMessageAt: r.read<DateTime>('last_message_at'),
          ));

  /// Every message of a chat, oldest first (times are kept to the second, so ties go by insertion).
  Future<List<CoachMessage>> messagesOf(String conversationId) => (select(coachMessages)
        ..where((m) => m.conversationId.equals(conversationId))
        ..orderBy([(m) => OrderingTerm.asc(m.createdAt), (m) => OrderingTerm.asc(m.rowId)]))
      .get();

  /// Removes a chat with its messages.
  Future<void> deleteConversation(String conversationId) => transaction(() async {
        await (delete(coachMessages)..where((m) => m.conversationId.equals(conversationId))).go();
        await (delete(coachConversations)..where((c) => c.id.equals(conversationId))).go();
      });

  Future<String> createConversation(CoachConversationsCompanion conv) =>
      into(coachConversations).insert(conv).then((_) => conv.id.value);

  Stream<List<CoachMessage>> watchMessages(String conversationId, {int limit = 50}) => (select(coachMessages)
        ..where((m) => m.conversationId.equals(conversationId))
        ..orderBy([(m) => OrderingTerm.asc(m.createdAt)])
        ..limit(limit))
      .watch();

  Future<void> insertMessage(CoachMessagesCompanion msg) => into(coachMessages).insert(msg);

  /// Removes a message that was never answered (e.g. refused with QUOTA_EXCEEDED).
  Future<void> deleteMessage(String messageId) => (delete(coachMessages)..where((m) => m.id.equals(messageId))).go();

  Future<void> updateMessageRating(String messageId, bool rating) =>
      (update(coachMessages)..where((m) => m.id.equals(messageId)))
          .write(CoachMessagesCompanion(satisfactionRating: Value(rating)));

  Future<void> markChangeApplied(String messageId) => (update(coachMessages)..where((m) => m.id.equals(messageId)))
      .write(const CoachMessagesCompanion(planChangeApplied: Value(true)));

  Future<CoachQuotaUsageData?> getQuota(String userId, String isoWeek) =>
      (select(coachQuotaUsage)..where((q) => q.userId.equals(userId) & q.isoWeek.equals(isoWeek))).getSingleOrNull();

  Future<void> upsertQuota(CoachQuotaUsageCompanion quota) => into(coachQuotaUsage).insertOnConflictUpdate(quota);
}
