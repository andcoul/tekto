import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../data/auth_service.dart';

/// Shown unless the build turns them off (`--dart-define=APPLE_SIGN_IN=false`), for a server where
/// the provider has no keys: a button that can only fail is never offered.
const kAppleSignIn = bool.fromEnvironment('APPLE_SIGN_IN', defaultValue: true);
const kGoogleSignIn = bool.fromEnvironment('GOOGLE_SIGN_IN', defaultValue: true);

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _showEmail = false;
  bool _creatingAccount = false;
  String? _error, _notice;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signInApple() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithApple();
    } catch (e) {
      if (mounted) setState(() => _error = AppLocalizations.of(context).authAppleFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInGoogle() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) setState(() => _error = AppLocalizations.of(context).authGoogleFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static const _minPassword = 8;

  Future<void> _signInEmail() async {
    if (_creatingAccount && _passwordController.text.length < _minPassword) {
      setState(() => _error = AppLocalizations.of(context).authPasswordShort(_passwordController.text.length));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = ref.read(authServiceProvider);
      final email = _emailController.text.trim();
      if (_creatingAccount) {
        final response = await auth.signUp(email, _passwordController.text);
        if (response.session == null) {
          // The server wants the address confirmed first: say so and offer the sign-in form.
          if (mounted) {
            setState(() {
              _creatingAccount = false;
              _error = null;
              _notice = AppLocalizations.of(context).authCheckEmail(email);
            });
          }
          return;
        }
      } else {
        await auth.signInWithEmail(email, _passwordController.text);
      }
      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        final l = AppLocalizations.of(context);
        setState(() => _error = _creatingAccount ? l.authCreateFailed : l.authInvalid);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => _showEmail ? _email(context) : _choices(context);

  Widget _errorText(BuildContext context) => Semantics(
        liveRegion: true,
        child: Text(_error!, textAlign: TextAlign.center, style: context.t.bodyMedium!.copyWith(color: context.c.bad)),
      );

  Widget _choices(BuildContext context) => Theme(
        data: AppTheme.dark, // white text over the photo in both modes
        child: Builder(builder: (context) {
          final l = AppLocalizations.of(context);
          return LightStatusBar(
              child: Scaffold(
            body: Stack(fit: StackFit.expand, children: [
              // The lower part of the picture, so the lifter stands above the title.
              const Align(
                alignment: Alignment.topCenter,
                child: FractionallySizedBox(
                    heightFactor: .74, child: LookPhoto('squat-tall', alignment: Alignment(0, .45))),
              ),
              // With very large text the words reach the bright part of the picture.
              Shade(
                  stops: const [0, .16, .4, .72, 1],
                  shade: largeText(context) ? const [.8, .8, .8, 1, 1] : const [.5, 0, 0, 1, 1]),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight - 76),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FitTitle(l.authTitle, size: 92, stackedSize: 80, maxLines: 2),
                          const SizedBox(height: 14),
                          Text(l.authBody, style: context.t.bodyLarge!.copyWith(fontSize: 17)),
                          const SizedBox(height: 20),
                          if (_error != null) ...[_errorText(context), const SizedBox(height: 12)],
                          if (kAppleSignIn) ...[
                            ElevatedButton.icon(
                              onPressed: _loading ? null : _signInApple,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white, foregroundColor: Colors.black),
                              icon: const TekIcon(Icons.apple, size: 22),
                              label: Text(l.authApple, textAlign: TextAlign.center),
                            ),
                            const SizedBox(height: 10)
                          ],
                          if (kGoogleSignIn) ...[
                            OutlinedButton(
                                onPressed: _loading ? null : _signInGoogle,
                                child: Text(l.authGoogle, textAlign: TextAlign.center)),
                            const SizedBox(height: 4),
                          ],
                          if (kAppleSignIn || kGoogleSignIn)
                            TextButton(
                              onPressed: _loading ? null : () => setState(() => _showEmail = true),
                              child: Text(l.authEmail, textAlign: TextAlign.center),
                            )
                          else
                            MainButton(
                                label: l.authEmail, chevrons: true, onPressed: () => setState(() => _showEmail = true)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: RoundButton(
                      icon: TekIcons.back,
                      label: MaterialLocalizations.of(context).backButtonTooltip,
                      onPhoto: true,
                      onPressed: () => context.go('/onboarding/welcome'),
                    ),
                  ),
                ),
              ),
            ]),
          ));
        }),
      );

  Widget _email(BuildContext context) {
    final l = AppLocalizations.of(context);
    final typed = _passwordController.text.length;
    final short = _creatingAccount && typed > 0 && typed < _minPassword;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 72,
        leading: Center(
          child: SlantIconButton(
            icon: LookIcons.back,
            label: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => setState(() {
              _showEmail = false;
              _error = null;
            }),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: AutofillGroup(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
            FitTitle(_creatingAccount ? l.authCreateTitle : l.authSignInTitle, size: 72, stackedSize: 64, maxLines: 2),
            const SizedBox(height: 24),
            Text(l.authEmailLabel, style: context.t.labelLarge),
            const SizedBox(height: 6),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(hintText: 'name@example.com'),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              autocorrect: false,
            ),
            const SizedBox(height: 16),
            Text(l.authPasswordLabel, style: context.t.labelLarge),
            const SizedBox(height: 6),
            TextField(
              controller: _passwordController,
              obscureText: true,
              autofillHints: [_creatingAccount ? AutofillHints.newPassword : AutofillHints.password],
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _loading ? null : _signInEmail(),
            ),
            if (_creatingAccount) ...[
              const SizedBox(height: 6),
              Text(short ? l.authPasswordShort(typed) : l.authPasswordRule,
                  style: context.t.bodySmall!.copyWith(color: short ? context.c.bad : null)),
            ],
            const SizedBox(height: 20),
            if (_notice case final notice?) ...[
              Semantics(
                  liveRegion: true, child: Text(notice, textAlign: TextAlign.center, style: context.t.bodyMedium)),
              const SizedBox(height: 12),
            ],
            if (_error != null) ...[_errorText(context), const SizedBox(height: 12)],
            ElevatedButton(
              onPressed: _loading ? null : _signInEmail,
              child: _loading
                  ? SizedBox.square(
                      dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: context.c.text2))
                  : Text(_creatingAccount ? l.authCreate : l.authSignIn),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => setState(() {
                _creatingAccount = !_creatingAccount;
                _error = null;
              }),
              child: Text(_creatingAccount ? l.authHaveAccount : l.authNew),
            ),
          ]),
        ),
      ),
    );
  }
}
