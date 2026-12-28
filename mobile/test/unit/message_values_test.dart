// Messages with several values: gen-l10n sorts undeclared placeholders alphabetically, which
// silently swaps values ("8 kg × 60"). Every such message declares its order in app_en.arb.
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';

void main() {
  test('every message with two or more values declares them, in both languages', () {
    Map<String, dynamic> arb(String l) => jsonDecode(File('lib/core/l10n/app_$l.arb').readAsStringSync());
    final en = arb('en'), fr = arb('fr');
    // A value is {name} or {name, plural, …}; plural bodies like =1{1 day} are text.
    Set<String> values(String s) => {
          for (final m in RegExp(r'(?<!other)(?<!=\d)\{([a-zA-Z]\w*)(?:, *plural,|\})').allMatches(s)) m[1]!,
        };
    for (final MapEntry(:key, :value) in en.entries) {
      if (key.startsWith('@')) continue;
      final used = values(value as String);
      expect(values(fr[key] as String), used, reason: '$key uses the same values in French');
      if (used.length < 2) continue;
      final declared = (en['@$key'] as Map?)?['placeholders'] as Map?;
      expect(declared?.keys.toSet(), used, reason: key);
    }
  });

  test('values land in the right place', () {
    final l = lookupAppLocalizations(const Locale('en'));
    expect(l.workoutLastTime('60', 'kg', 6), 'Last time 60 kg × 6.');
    expect(l.workoutSetAim(1, 3, '8–10'), 'Set 1 of 3. Aim for 8–10');
    expect(l.homeWeekLink(3, 8), 'Week 3 of 8');
    expect(l.homeSessionMeta(5, 45), '5 exercises, about 45 min.');
    expect(l.paywallYourLift('Back squat', 5), 'Back squat, 5 reps');
    expect(l.summaryTitleLine('Lower body', 48), 'Lower body, 48 min');
    expect(l.planTargetRange('84', '88', 'kg'), contains('84'));
    expect(
        l.planTargetRange('84', '88', 'kg').indexOf('84'), lessThan(l.planTargetRange('84', '88', 'kg').indexOf('88')));
    expect(l.reportBalanceSub(14, 18), contains('14 to 18'));
    final fr = lookupAppLocalizations(const Locale('fr'));
    expect(fr.workoutLastTime('60', 'kg', 6), contains('60 kg × 6'));
    expect(fr.homeWeekLink(3, 8), contains('3'));
  });
}
