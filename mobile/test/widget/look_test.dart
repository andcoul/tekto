// T277 — the building blocks of the design of 2026-12-30.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/shared/widgets/look.dart';

void main() {
  testWidgets('no word is cut at very large text: the type gets smaller instead', (tester) async {
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(2)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
              width: 160, child: WholeWords('Entraînement supplémentaire', style: AppTheme.dark.textTheme.titleLarge)),
        ),
      ),
    ));
    final box = tester.renderObject<RenderParagraph>(find.byType(RichText));
    expect(box.getMaxIntrinsicWidth(double.infinity), greaterThan(160));
    expect(box.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(160), reason: 'its longest word fits');
  });

  testWidgets('a large title is read as written, and fits its room on as few lines as it can', (tester) async {
    Future<Text> title(String text, double width) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: FitTitle(text, size: 80, stackedSize: 66, maxLines: 3)),
        ),
      ));
      expect(find.bySemanticsLabel(text), findsOneWidget);
      expect(tester.getSize(find.byType(FitTitle)).width, lessThanOrEqualTo(width));
      return tester.widget<Text>(find.byType(Text));
    }

    expect((await title('Legs', 300)).data, 'Legs');
    expect((await title('Conventional deadlift', 300)).data, 'Conventional\ndeadlift');
  });
}
