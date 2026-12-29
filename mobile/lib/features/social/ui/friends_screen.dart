// Friends (FR-049, FR-050), opened from Profile: their workouts with reactions, and the weekly
// ranking as a plain list. Requests and invites are here too.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/time_ago.dart';
import '../../../shared/utils/weight_units.dart';
import '../../../shared/widgets/muscle_figure.dart';
import '../../../shared/widgets/tek.dart';
import '../../profile/data/profile_photo.dart';
import '../../workout/domain/workout_providers.dart';
import '../data/social_api.dart';
import 'social_widgets.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key, this.ranking = false});
  final bool ranking;

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  late bool _ranking = widget.ranking;

  Future<void> _refresh() async {
    ref
      ..invalidate(feedProvider)
      ..invalidate(leaderboardProvider)
      ..invalidate(friendRequestsProvider)
      ..invalidate(profilePhotoProvider);
    try {
      await ref.read(_ranking ? leaderboardProvider.future : feedProvider.future);
    } on Object {
      // Offline: the list shows its own message.
    }
  }

  void _add() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const AddFriendSheet(),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final me = ref.watch(currentUserIdProvider);
    final requests = ref.watch(friendRequestsProvider).value ?? const <FriendRequest>[];
    const loading = Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));
    final error = EmptyState(
      icon: CupertinoIcons.wifi_slash,
      title: l.friendsTitle,
      text: l.feedLoadError,
      action: SmallButton(label: l.commonTryAgain, onPressed: _refresh),
    );
    final empty = EmptyState(
      icon: CupertinoIcons.person_2,
      title: l.feedEmpty,
      text: l.feedEmptyBody,
      action: SmallButton(label: l.friendsAddTitle, icon: CupertinoIcons.person_add, primary: true, onPressed: _add),
    );

    return Scaffold(
      appBar: AppBar(leading: const TekBack(), title: Text(l.friendsTitle), actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: RoundButton(
              key: const ValueKey('friends-add'),
              icon: CupertinoIcons.person_add,
              label: l.friendsAddTitle,
              onPressed: _add),
        ),
      ]),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            TekSegments<bool>(
              items: {false: l.friendsTabWorkouts, true: l.friendsTabRanking},
              value: _ranking,
              onChanged: (v) => setState(() => _ranking = v),
              keyOf: (v) => ValueKey(v ? 'friends-ranking' : 'friends-workouts'),
            ),
            const SizedBox(height: 16),
            if (requests.isNotEmpty) ...[_Requests(requests: requests), const SizedBox(height: 20)],
            if (_ranking)
              ...switch (ref.watch(leaderboardProvider)) {
                AsyncData(:final value) when value.length < 2 => [empty],
                AsyncData(:final value) => [_Ranking(board: value, me: me)],
                AsyncError() => [error],
                _ => [loading],
              }
            else ...[
              const ShareOptInCard(),
              ...switch (ref.watch(feedProvider)) {
                AsyncData(:final value) when value.isEmpty => [empty],
                AsyncData(:final value) => [
                    for (final p in value)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: PostCard(post: p, mine: p.userId == me),
                      ),
                  ],
                AsyncError() => [error],
                _ => [loading],
              },
            ],
            const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(CupertinoIcons.lock, size: 15, color: context.c.text2),
              const SizedBox(width: 8),
              Expanded(child: Text(l.friendsPrivacy, style: context.t.bodySmall)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Requests extends ConsumerWidget {
  const _Requests({required this.requests});
  final List<FriendRequest> requests;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    Future<void> act(Future<void> Function(SocialApi) f) async {
      try {
        await f(ref.read(socialApiProvider));
        ref
          ..invalidate(friendRequestsProvider)
          ..invalidate(leaderboardProvider)
          ..invalidate(feedProvider);
      } on Object {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.feedLoadError)));
      }
    }

    return TekGroup(header: l.friendsRequests, children: [
      for (final r in requests)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              InitialsAvatar(name: r.displayName),
              const SizedBox(width: 12),
              Expanded(child: Text(r.displayName, style: context.t.titleMedium)),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              SmallButton(label: l.friendsAccept, primary: true, onPressed: () => act((a) => a.accept(r.friendshipId))),
              SmallButton(label: l.friendsDecline, onPressed: () => act((a) => a.remove(r.friendshipId))),
            ]),
          ]),
        ),
    ]);
  }
}

/// A plain list: no podium, no colours for first place (FR-050).
class _Ranking extends StatelessWidget {
  const _Ranking({required this.board, required this.me});
  final List<LeaderboardEntry> board;
  final String? me;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c, t = context.t;
    return TekGroup(header: l.friendsWeek, footer: l.friendsScoreNote, inset: 104, children: [
      for (final (i, e) in board.indexed)
        MergeSemantics(
          key: ValueKey('board-${e.userId}'),
          child: ColoredBox(
            color: e.userId == me ? c.fill : Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                SizedBox(width: 24, child: Text('${i + 1}', style: e.userId == me ? t.titleMedium : t.bodyMedium)),
                const SizedBox(width: 6),
                PersonAvatar(userId: e.userId, name: e.displayName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.userId == me ? l.friendsYou : e.displayName,
                        style: e.userId == me ? t.titleMedium : t.bodyLarge),
                    Text(
                        e.lastTrainedAt == null
                            ? l.friendsNeverTrained
                            : l.friendsLastTrained(timeAgo(l, e.lastTrainedAt!, DateTime.now())),
                        style: t.bodyMedium),
                  ]),
                ),
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${e.score}', style: AppText.number(22, color: c.text)),
                  if (e.change != 0)
                    Text(_signed(e.change), semanticsLabel: l.friendsChange(_signed(e.change)), style: t.bodySmall),
                ]),
              ]),
            ),
          ),
        ),
    ]);
  }

  static String _signed(int n) => n > 0 ? '+$n' : '−${-n}';
}

/// One finished workout of a friend.
class PostCard extends ConsumerStatefulWidget {
  const PostCard({super.key, required this.post, required this.mine});
  final FeedPost post;
  final bool mine;

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  late String? _mine = widget.post.myReaction;
  late Map<String, int> _counts = Map.of(widget.post.reactions);

  Future<void> _react(String emoji) async {
    final before = (_mine, Map.of(_counts));
    final next = _mine == emoji ? null : emoji;
    setState(() {
      if (_mine != null) _counts[_mine!] = (_counts[_mine!] ?? 1) - 1;
      if (next != null) _counts[next] = (_counts[next] ?? 0) + 1;
      _mine = next;
    });
    try {
      await ref.read(socialApiProvider).react(widget.post.workoutLogId, next);
    } on Object {
      if (mounted) {
        setState(() {
          _mine = before.$1;
          _counts = before.$2;
        }); // offline: undo
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final p = widget.post;
    final unit = ref.watch(userPrefsProvider).value?.unit ?? 'kg';
    final levels = p.groupLevels;
    final back = levels.keys.any((g) => (kGroupParts[g]?[FigureView.back] ?? const []).isNotEmpty) &&
        !levels.keys.any((g) => (kGroupParts[g]?[FigureView.front] ?? const []).isNotEmpty);
    final volume = NumberFormat.decimalPattern(lang).format(kgToUnit(p.volumeKg, unit).round());
    // The three reactions fixed by FR-049: what people send, not interface icons.
    final reactions = {
      kReactions[0]: (CupertinoIcons.bolt_fill, l.friendsReactStrong),
      kReactions[1]: (CupertinoIcons.flame_fill, l.friendsReactFire),
      kReactions[2]: (CupertinoIcons.hand_thumbsup_fill, l.friendsReactClap),
    };
    return Panel(
      key: ValueKey('post-${p.workoutLogId}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          PersonAvatar(userId: p.userId, name: p.displayName),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.mine ? l.friendsYou : p.displayName, style: t.titleMedium),
              Text(
                  l.friendsPostMeta(
                      lang == 'fr' ? p.sessionNameFr : p.sessionNameEn, timeAgo(l, p.finishedAt, DateTime.now())),
                  style: t.bodyMedium),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          ExcludeSemantics(
              child: MuscleFigure(view: back ? FigureView.back : FigureView.front, groupLevels: levels, height: 150)),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (p.recordSlugs.isNotEmpty) ...[
                Text(l.feedRecords(p.recordSlugs.length), style: t.titleMedium!.copyWith(color: context.c.warm)),
                const SizedBox(height: 10),
              ],
              for (final line in [l.feedMinutes(p.durationMin), '$volume $unit', l.progressSets(p.setCount)])
                Text(line, style: t.bodyLarge!.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (final MapEntry(key: e, value: (icon, name)) in reactions.entries)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: e == kReactions.last ? 0 : 8),
                child: TekChip(
                  key: ValueKey('react-${p.workoutLogId}-$e'),
                  icon: icon,
                  label: '${_counts[e] ?? 0}',
                  semanticLabel: l.friendsReactLabel(name, _counts[e] ?? 0),
                  selected: _mine == e,
                  onTap: widget.mine ? null : () => _react(e),
                  expand: true,
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// Invite by link or username (FR-049).
class AddFriendSheet extends ConsumerStatefulWidget {
  const AddFriendSheet({super.key});

  @override
  ConsumerState<AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends ConsumerState<AddFriendSheet> {
  final _friend = TextEditingController(), _own = TextEditingController();
  String? _message;
  bool _ok = false, _busy = false;

  @override
  void dispose() {
    _friend.dispose();
    _own.dispose();
    super.dispose();
  }

  Future<void> _do(Future<void> Function(SocialApi) action, String done) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    var ok = false;
    String message;
    try {
      await action(ref.read(socialApiProvider));
      ok = true;
      message = done;
    } on UserNotFound {
      message = l.friendsNotFound;
    } on UsernameTaken {
      message = l.friendsUsernameTaken;
    } on Object {
      message = l.feedLoadError;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _ok = ok;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final me = ref.watch(myIdentityProvider).value;
    return SheetFrame(
      title: l.friendsAddTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ElevatedButton.icon(
          key: const ValueKey('share-link'),
          icon: const Icon(CupertinoIcons.link, size: 20),
          label: Text(l.friendsShareInvite),
          onPressed: me == null
              ? null
              : () async {
                  await Clipboard.setData(ClipboardData(text: me.inviteLink.toString()));
                  if (mounted) {
                    setState(() {
                      _ok = true;
                      _message = l.friendsLinkCopied;
                    });
                  }
                },
        ),
        const SizedBox(height: 18),
        Text(l.friendsFindUser, style: context.t.bodyMedium),
        const SizedBox(height: 6),
        TextField(
          key: const ValueKey('friend-username'),
          controller: _friend,
          autocorrect: false,
          textCapitalization: TextCapitalization.none,
          decoration: InputDecoration(hintText: l.friendsUsernameHint, prefixText: '@'),
          onChanged: (_) => setState(() => _message = null),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _friend.text.trim().isEmpty || _busy
              ? null
              : () => _do((a) => a.addByUsername(_friend.text), l.friendsRequestSent),
          child: Text(l.friendsSendRequest),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(_message!, style: context.t.titleMedium!.copyWith(color: _ok ? context.c.good : context.c.bad)),
          ),
        ],
        const SizedBox(height: 12),
        Text(l.friendsAcceptNote, style: context.t.bodySmall),
        if (me != null) ...[
          const SizedBox(height: 18),
          if (me.username case final u?)
            Text(l.friendsYourUsername(u), style: context.t.bodyMedium)
          else ...[
            Text(l.friendsSetUsername, style: context.t.titleMedium),
            const SizedBox(height: 6),
            TextField(
              controller: _own,
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              decoration: InputDecoration(prefixText: '@', helperText: l.friendsUsernameRules, helperMaxLines: 3),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: isValidUsername(_own.text) && !_busy
                  ? () => _do((a) async {
                        await a.setUsername(_own.text);
                        ref.invalidate(myIdentityProvider);
                      }, l.friendsYourUsername(_own.text.trim().toLowerCase()))
                  : null,
              child: Text(l.profileEditSave),
            ),
          ],
        ],
      ]),
    );
  }
}
