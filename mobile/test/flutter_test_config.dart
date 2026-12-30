// Loads the app's own fonts before every test, so "does it fit" is measured with the real, narrow
// letters and not with the wide squares Flutter's tests draw by default.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, files) in [
    ('Archivo', ['Archivo', 'Archivo-Italic']),
    ('ArchivoCaps', ['ArchivoCaps-Italic']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    }
    await loader.load();
  }
  await testMain();
}
