import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/coach/data/coach_conversation_repository.dart';
import 'package:tekto/features/coach/domain/coach_provider.dart';
import 'package:tekto/shared/widgets/tek.dart';

/// Past coach chats by day (FR-016, T263). Returns the id of the chat to reopen, or null.
Future<String?> showPastChats(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.c.bg,
      builder: (_) => const PastChatsSheet(),
    );

class PastChatsSheet extends ConsumerWidget {
  const PastChatsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final chats = ref.watch(coachChatsProvider).value;
    final now = ref.watch(clockProvider)().toLocal();

    final days = <DateTime, List<CoachChat>>{};
    for (final chat in chats ?? const <CoachChat>[]) {
      days.putIfAbsent(DateUtils.dateOnly(chat.lastMessageAt.toLocal()), () => []).add(chat);
    }

    return SheetFrame(
      title: l.coachPastChats,
      subtitle: l.coachPastChatsKept(CoachConversationRepository.keptDays),
      height: 0.85,
      child: chats == null
          ? const SizedBox()
          : chats.isEmpty
              ? EmptyState(icon: CupertinoIcons.chat_bubble, title: l.coachNoPastChats, text: l.coachNoPastChatsBody)
              : ListView(children: [
                  for (final MapEntry(key: day, value: list) in days.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: TekGroup(header: _dayName(l, day, now), children: [
                        for (final chat in list)
                          TekRow(
                            key: ValueKey('chat-${chat.id}'),
                            title: _short(chat.firstQuestion ?? l.coachTitle),
                            onTap: () => Navigator.pop(context, chat.id),
                            trailing: IconButton(
                              tooltip: l.coachDeleteChat,
                              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                              icon: Icon(CupertinoIcons.trash, size: 19, color: context.c.text2),
                              onPressed: () => _delete(context, ref, chat.id),
                            ),
                          ),
                      ]),
                    ),
                ]),
    );
  }

  /// A long question is cut, so every chat stays a short row.
  static String _short(String text) {
    final line = text.replaceAll(RegExp(r'\s+'), ' ').characters;
    return line.length <= 70 ? line.string : '${line.take(70).string.trimRight()}…';
  }

  static String _dayName(AppLocalizations l, DateTime day, DateTime now) {
    if (DateUtils.isSameDay(day, now)) return l.coachToday;
    if (DateUtils.isSameDay(day, DateTime(now.year, now.month, now.day - 1))) return l.coachYesterday;
    return DateFormat.MMMMd(l.localeName).format(day);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final l = AppLocalizations.of(context);
    final coach = ref.read(coachControllerProvider.notifier);
    final ok = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(l.coachDeleteChatTitle),
        content: Text(l.coachDeleteChatBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancelButton)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: ctx.c.bad),
            child: Text(l.coachDeleteChat),
          ),
        ],
      ),
    );
    if (ok ?? false) await coach.deleteChat(id);
  }
}
