// Opening a friend's invite link (FR-049): accepting makes you friends at once.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../data/social_api.dart';

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key, required this.code});
  final String code;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      await ref.read(socialApiProvider).acceptInvite(widget.code);
      ref
        ..invalidate(leaderboardProvider)
        ..invalidate(feedProvider);
      if (mounted) context.go('/friends');
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AppLocalizations.of(context).friendsInviteInvalid;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void leave() => context.canPop() ? context.pop() : context.go('/home');
    return DockedPage(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(icon: const Icon(CupertinoIcons.xmark), tooltip: l.closeLabel, onPressed: leave),
      ),
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
      dock: [
        ElevatedButton(onPressed: _busy ? null : _accept, child: Text(l.friendsAccept)),
        TextButton(onPressed: leave, child: Text(l.friendsNotNow)),
      ],
      children: [
        Icon(CupertinoIcons.person_2_fill, size: 64, color: context.c.text2),
        Semantics(
            header: true,
            child: Text(l.friendsInviteTitle, style: context.t.headlineLarge, textAlign: TextAlign.center)),
        Text(l.friendsInviteBodyNew, style: context.t.bodyMedium, textAlign: TextAlign.center),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(_error!,
                style: context.t.titleMedium!.copyWith(color: context.c.bad), textAlign: TextAlign.center),
          ),
      ],
    );
  }
}
