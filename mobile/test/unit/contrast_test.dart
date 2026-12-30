import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/theme/app_theme.dart';

/// WCAG contrast between two solid colours, 1 to 21.
double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  final looks = {
    'dark': TekColors.dark,
    'light': TekColors.light,
    'on a photo': TekColors.hero,
    'on chalk': TekColors.chalk,
  };

  for (final MapEntry(key: name, value: c) in looks.entries) {
    test('$name: secondary text is easy to read on every surface', () {
      for (final (surface, least) in [(c.bg, 7.0), (c.group, 7.0), (c.bar, 7.0), (c.fill, 6.5), (c.soft, 6.5)]) {
        expect(contrast(c.text2, surface), greaterThanOrEqualTo(least));
        expect(contrast(c.text, surface), greaterThan(contrast(c.text2, surface)));
      }
    });

    test('$name: errors, selected items and the main button are readable', () {
      expect(contrast(c.bad, c.bg), greaterThanOrEqualTo(4.5));
      expect(contrast(c.bad, c.group), greaterThanOrEqualTo(4.5));
      expect(contrast(c.on, c.tint), greaterThanOrEqualTo(7));
      expect(contrast(c.onAction, c.action), greaterThanOrEqualTo(7));
    });

    test('$name: bars and tracks stand out from what they lie on', () {
      for (final surface in [c.bg, c.group]) {
        expect(contrast(c.track, surface), greaterThanOrEqualTo(2.9));
        expect(contrast(c.heat.first, surface), greaterThanOrEqualTo(2.9));
      }
    });
  }

  test('the hint in an empty field is readable', () {
    expect(contrast(Palette.placeholder, TekColors.dark.fill), greaterThanOrEqualTo(7));
  });
}
