import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/core/theme/appearance.dart';
import 'package:tekto/features/settings/domain/settings_service.dart';
import 'package:tekto/features/subscription/domain/entitlement_provider.dart';
import 'package:tekto/features/workout/domain/workout_providers.dart';
import 'package:tekto/shared/widgets/tek.dart';
import 'package:url_launcher/url_launcher.dart';

/// Settings (T091): language (FR-033), units (FR-034), health sync (FR-012), regenerate plan
/// (FR-046 / FR-002), subscription, data export and account deletion (FR-037), privacy policy
/// (FR-038). Preferences save to the device and sync later, so they work offline.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  ExportLink? _export;
  bool _busy = false;

  SettingsService? get _service => ref.read(settingsServiceProvider);

  @override
  void initState() {
    super.initState();
    // The device may have changed zone since the last launch (travel).
    WidgetsBinding.instance.addPostFrameCallback((_) => _service?.syncTimezone().catchError((Object _) => false));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final service = ref.watch(settingsServiceProvider);
    final settings = service == null ? null : ref.watch(userSettingsProvider(service)).value;

    final entitlement = ref.watch(entitlementProvider).value;
    final language = settings?.language ?? Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(leading: const TekBack(), title: Text(l.settingsTitle)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        _MembershipCard(
          name: settings?.displayName ?? l.settingsGuest,
          isPro: entitlement?.isPro ?? false,
          onTap: () => context.push('/settings/subscription'),
        ),
        const SizedBox(height: 24),
        TekGroup(inset: 62, children: [
          TekRow(
              leading: const IconBadge(CupertinoIcons.slider_horizontal_3),
              title: l.settingsEditProfile,
              onTap: () => context.push('/settings/profile')),
          TekRow(
            leading: const IconBadge(CupertinoIcons.arrow_2_circlepath),
            title: l.settingsRegeneratePlan,
            chevron: false,
            onTap: _busy || service == null ? null : _regenerate,
          ),
        ]),
        const SizedBox(height: 24),
        TekGroup(inset: 62, header: l.settingsPreferences, children: [
          _ChoiceRow(
            icon: CupertinoIcons.globe,
            title: l.settingsLanguage,
            items: const {'en': 'English', 'fr': 'Français'},
            value: language,
            onChanged: (v) => _change((s) => s.setLanguage(v)),
          ),
          _ChoiceRow(
            icon: CupertinoIcons.moon,
            title: l.settingsAppearance,
            width: double.infinity, // three names need the whole line
            items: {
              ThemeMode.system.name: l.settingsAppearanceSystem,
              ThemeMode.light.name: l.settingsAppearanceLight,
              ThemeMode.dark.name: l.settingsAppearanceDark,
            },
            value: ref.watch(appearanceProvider).name,
            onChanged: (v) => _setAppearance(ThemeMode.values.byName(v)),
          ),
          _ChoiceRow(
            icon: CupertinoIcons.gauge,
            width: 116,
            title: l.settingsUnits,
            items: const {'kg': 'kg', 'lb': 'lb'},
            value: settings?.unit ?? 'kg',
            onChanged: (v) => _change((s) => s.setUnit(v)),
          ),
          _SwitchRow(
            icon: CupertinoIcons.heart,
            title: Theme.of(context).platform == TargetPlatform.iOS ? l.settingsHealthApple : l.settingsHealthAndroid,
            value: settings?.healthSyncEnabled ?? false,
            onChanged: service == null ? null : _setHealth,
          ),
        ]),
        const SizedBox(height: 24),
        // Friends (FR-049): the name friends see, and whether workouts are posted to them.
        TekGroup(inset: 62, header: l.settingsFriends, footer: l.settingsShareWorkoutsBody, children: [
          _SwitchRow(
            key: const ValueKey('settings-share-workouts'),
            icon: CupertinoIcons.person_2,
            title: l.settingsShareWorkouts,
            value: settings?.shareWorkouts ?? false,
            onChanged: service == null ? null : (v) => _change((s) => s.setShareWorkouts(v)),
          ),
          TekRow(
            key: const ValueKey('settings-display-name'),
            leading: const IconBadge(CupertinoIcons.person),
            title: l.settingsDisplayName,
            value: settings?.displayName ?? l.settingsDisplayNameUnset,
            onTap: service == null ? null : () => _editName(settings?.displayName),
          ),
        ]),
        const SizedBox(height: 24),
        TekGroup(inset: 62, header: l.settingsPrivacy, children: [
          TekRow(
            leading: const IconBadge(CupertinoIcons.square_arrow_up),
            title: l.settingsExportData,
            subtitle: l.settingsExportDataConfirm,
            chevron: false,
            onTap: _busy || service == null ? null : _exportData,
          ),
          if (_export case final link?)
            TekRow(
              key: const Key('export-link'),
              leading: const IconBadge(CupertinoIcons.checkmark_alt),
              title: l.settingsExportReady,
              trailing: SmallButton(
                label: l.settingsExportOpen,
                primary: true,
                onPressed: () => launchUrl(link.url, mode: LaunchMode.externalApplication),
              ),
            ),
          TekRow(
            leading: const IconBadge(CupertinoIcons.lock),
            title: l.settingsPrivacyPolicy,
            onTap: () => launchUrl(Uri.parse(kPrivacyPolicyUrl), mode: LaunchMode.externalApplication),
          ),
          TekRow(
            leading: const IconBadge(CupertinoIcons.heart_circle),
            title: l.settingsHealthNote,
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => SheetFrame(
                title: l.healthDisclaimerTitle,
                child: Text(l.healthDisclaimerBody, style: context.t.bodyLarge),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 24),
        TekGroup(inset: 62, children: [
          TekRow(
            key: const ValueKey('log-out'),
            leading: const IconBadge(CupertinoIcons.square_arrow_right),
            title: l.settingsLogOut,
            chevron: false,
            onTap: _busy || service == null ? null : _logOut,
          ),
          TekRow(
            leading: IconBadge(CupertinoIcons.trash, color: context.c.bad),
            title: l.settingsDeleteAccount,
            color: context.c.bad,
            onTap: _busy || service == null ? null : () => context.push('/settings/delete'),
          ),
        ]),
      ]),
    );
  }

  /// Saves one preference; says so when it could not be saved, so a switch never fails silently.
  Future<void> _change(Future<void> Function(SettingsService) save) async {
    final service = _service;
    if (service == null) return;
    try {
      await save(service);
      ref.invalidate(userPrefsProvider);
    } on Object {
      if (mounted) _toast(AppLocalizations.of(context).settingsSaveFailed);
    }
  }

  Future<void> _setAppearance(ThemeMode mode) async {
    try {
      await ref.read(appearanceProvider.notifier).set(mode);
    } on Object {
      if (mounted) _toast(AppLocalizations.of(context).settingsSaveFailed);
    }
  }

  /// Turning it on asks the phone for permission first (FR-012).
  Future<void> _setHealth(bool on) async {
    if (on) {
      var allowed = false;
      try {
        allowed = await ref.read(healthPlatformProvider).requestAuthorization();
      } on Object {
        // No health app on this phone, or the app may not use it.
      }
      if (!allowed) {
        if (mounted) _toast(AppLocalizations.of(context).settingsHealthDenied);
        return;
      }
    }
    await _change((s) => s.setHealthSync(on));
  }

  void _toast(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editName(String? current) async {
    final l = AppLocalizations.of(context);
    final ctrl = TextEditingController(text: current ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.settingsDisplayName),
        content: TextField(controller: ctrl, autofocus: true, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancelButton)),
          TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text(l.profileEditSave)),
        ],
      ),
    );
    if (name != null) await _change((s) => s.setDisplayName(name));
  }

  Future<void> _regenerate() async {
    final l = AppLocalizations.of(context);
    final ok = await _confirm(
      title: l.settingsRegeneratePlan,
      body: l.settingsRegeneratePlanBody,
      action: l.settingsRegenerateConfirm,
    );
    if (ok != true) return;
    await _run(() async {
      try {
        await _service!.regeneratePlan();
        if (mounted) _toast(l.settingsRegenerateDone);
      } on Object {
        if (mounted) _toast(l.settingsRegenerateFailed);
      }
    });
  }

  Future<void> _exportData() async {
    final l = AppLocalizations.of(context);
    await _run(() async {
      try {
        final link = await _service!.exportData();
        if (mounted) setState(() => _export = link);
      } on Object {
        if (mounted) _toast(l.settingsExportFailed);
      }
    });
  }

  Future<void> _logOut() async {
    final l = AppLocalizations.of(context);
    final ok = await _confirm(title: l.settingsLogOut, body: l.settingsLogOutConfirm, action: l.settingsLogOut);
    if (ok != true || !mounted) return;
    await _run(() async {
      var out = await _service!.logOut();
      if (!out && mounted) {
        final anyway =
            await _confirm(title: l.settingsLogOut, body: l.settingsLogOutPending, action: l.settingsLogOutAnyway);
        if (anyway == true) out = await _service!.logOut(force: true);
      }
      if (out && mounted) context.go('/onboarding/welcome');
    });
  }

  Future<bool?> _confirm({required String title, required String body, required String action}) =>
      _ask(context, title: title, body: body, action: action);
}

Future<bool?> _ask(BuildContext context,
        {required String title, required String body, required String action, bool destructive = false}) =>
    showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppLocalizations.of(ctx).cancelButton)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: destructive ? TextButton.styleFrom(foregroundColor: ctx.c.bad) : null,
            child: Text(action),
          ),
        ],
      ),
    );

/// Account deletion (FR-037), in two steps (T091): this page explains what goes, then one last
/// confirmation.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  bool _busy = false;

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final service = ref.read(settingsServiceProvider);
    if (service == null) return;
    final ok = await _ask(
      context,
      title: l.settingsDeleteAccountFinalTitle,
      body: l.settingsDeleteAccountFinalBody,
      action: l.settingsDeleteAccountConfirmSecond,
      destructive: true,
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await service.deleteAccount();
      HapticFeedback.mediumImpact();
      if (mounted) context.go('/onboarding/welcome');
    } on Object {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.settingsDeleteFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), c = context.c;
    return DockedPage(
      appBar: AppBar(title: Text(l.settingsDeleteAccount)),
      dock: [
        ElevatedButton(
          key: const ValueKey('delete-account'),
          style: ElevatedButton.styleFrom(backgroundColor: c.bad, foregroundColor: c.bg),
          onPressed: _busy ? null : _delete,
          child: Text(l.deleteButton),
        ),
        TextButton(onPressed: () => context.pop(), child: Text(l.deleteKeep)),
      ],
      children: [
        Semantics(header: true, child: Text(l.deleteHead, style: context.t.headlineMedium)),
        Text(l.deleteIntro, style: context.t.bodyLarge),
        TekGroup(children: [
          TekRow(title: l.deleteWorkouts),
          TekRow(title: l.deletePlan),
          TekRow(title: l.deleteFriends),
        ]),
        CoachNote(text: l.deleteStoreNote),
        OutlinedButton(onPressed: () => context.pop(), child: Text(l.deleteExportFirst)),
      ],
    );
  }
}

final userSettingsProvider = StreamProvider.autoDispose.family<UserSettings?, SettingsService>((ref, s) => s.watch());

/// Whose app this is and what it includes; opens the subscription.
class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.name, required this.isPro, required this.onTap});
  final String name;
  final bool isPro;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PhotoStrip(
      image: 'assets/images/hero-curl.jpg',
      height: 156,
      onTap: onTap,
      child: Builder(
        builder: (context) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(name, style: context.t.headlineSmall),
          const SizedBox(height: 10),
          PhotoTag('Tekto ${isPro ? l.subscriptionProBadge : l.subscriptionFreeBadge}',
              icon: isPro ? CupertinoIcons.star_fill : null, strong: isPro),
          const SizedBox(height: 12),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: Text(l.settingsSubscription, style: context.t.labelLarge!.copyWith(color: context.c.tint))),
            const SizedBox(width: 4),
            Icon(CupertinoIcons.chevron_forward, size: 13, color: context.c.tint),
          ]),
        ]),
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow(
      {required this.icon,
      required this.title,
      required this.items,
      required this.value,
      required this.onChanged,
      this.width = 166});
  final IconData icon;
  final String title;
  final Map<String, String> items;
  final String value;
  final ValueChanged<String> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SizedBox(
          width: double.infinity, // a Wrap is only as wide as its content without it
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            spacing: 12,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconBadge(icon),
                const SizedBox(width: 12),
                Flexible(child: Text(title, style: context.t.bodyLarge)),
              ]),
              SizedBox(width: width, child: TekSegments<String>(items: items, value: value, onChanged: onChanged)),
            ],
          ),
        ),
      );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({super.key, required this.icon, required this.title, required this.value, required this.onChanged});
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        secondary: IconBadge(icon),
        horizontalTitleGap: 12,
        title: Text(title, style: context.t.bodyLarge),
        activeTrackColor: context.c.tint,
        value: value,
        onChanged: onChanged,
      );
}
