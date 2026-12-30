import 'package:flutter/material.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';

/// "Beta" label on form-check surfaces at launch (FR-022, US4 scenario 6).
class BetaBadge extends StatelessWidget {
  const BetaBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      label: l.formCheckBetaNote,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(color: context.c.fill, shape: const SlantBorder(cut: 6)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
          child: Text(l.formCheckBeta,
              style: context.t.labelMedium!.copyWith(color: context.c.text, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
