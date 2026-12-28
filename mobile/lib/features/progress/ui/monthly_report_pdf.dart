import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'monthly_report_screen.dart';

/// The report as an A4 page. Built on the phone: nothing is sent anywhere (FR-059).
Future<Uint8List> buildReportPdf(ReportText t) async {
  Future<pw.Font> font(String name) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  final regular = await font('Geist-Regular');
  final bold = await font('Geist-SemiBold');
  final display = await font('BricolageGrotesque-ExtraBold');
  const muted = PdfColor.fromInt(0xFF555B6B), line = PdfColor.fromInt(0xFFD5D9E3), good = PdfColor.fromInt(0xFF1B6B3A);
  final l = t.l, r = t.r;

  final sub = pw.TextStyle(color: muted, fontSize: 10);
  pw.Widget head(String title, [String? subtitle]) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 22, bottom: 6),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 16)),
          if (subtitle != null) pw.Text(subtitle, style: sub),
        ]),
      );
  pw.Widget row(String title, String? subtitle, [String? value, PdfColor? color]) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 6),
        decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: line, width: 0.7))),
        child: pw.Row(children: [
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(title),
              if (subtitle != null) pw.Text(subtitle, style: sub),
            ]),
          ),
          if (value != null) pw.Text(value, style: pw.TextStyle(font: bold, color: color)),
        ]),
      );

  final doc = pw.Document(title: 'Tekto, ${t.month}', theme: pw.ThemeData.withFont(base: regular, bold: bold));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(48),
    build: (_) => [
      pw.Text('Tekto. ${l.reportKicker}', style: sub),
      pw.Text(t.month, style: pw.TextStyle(font: display, fontSize: 38)),
      pw.SizedBox(height: 8),
      pw.Text(t.intro),
      head(l.reportStrength, l.reportStrengthSub),
      if (r.lifts.isEmpty) pw.Text(l.reportStrengthNone, style: sub),
      for (final c in r.lifts.take(8)) row(t.lift(c.slug), t.fromTo(c), t.change(c), c.up ? good : muted),
      if (r.muscles.isNotEmpty) ...[
        head(l.reportBalance, l.reportBalanceSub(r.targetMin, r.targetMax)),
        for (final m in r.muscles)
          row(t.group(m.group), m.under ? l.reportUnder(t.group(m.group)) : null,
              l.progressSets(m.setsPerWeek.round())),
      ],
      if (r.advice.isNotEmpty) ...[
        head(l.reportNext(t.nextMonth)),
        for (final a in r.advice.map(t.advice)) row(a.$1, a.$2),
      ],
      pw.SizedBox(height: 20),
      pw.Text(l.reportNote, style: sub),
    ],
  ));
  return doc.save();
}
