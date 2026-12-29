// T197: changing the profile photo (FR-053): choose, frame, save, remove; offline and refused access.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/core/theme/app_theme.dart';
import 'package:tekto/features/profile/data/profile_photo.dart';
import 'package:tekto/features/profile/ui/profile_photo_editor.dart';
import 'package:tekto/features/social/ui/social_widgets.dart';

import '../helpers/fake_photo_store.dart';

/// 300 × 600: red above, green in the middle, blue below.
Uint8List _tall() {
  final i = img.Image(width: 300, height: 600);
  for (final p in i) {
    p.setRgb(p.y < 200 ? 255 : 0, p.y >= 200 && p.y < 400 ? 255 : 0, p.y >= 400 ? 255 : 0);
  }
  return Uint8List.fromList(img.encodePng(i));
}

void main() {
  late FakePhotoStore store;
  late FakePhotoFile file;
  setUp(() {
    store = FakePhotoStore();
    file = FakePhotoFile();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(WidgetTester tester, {Future<Uint8List?> Function(ImageSource)? pick}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('me'),
        photoStoreProvider.overrideWithValue(store),
        photoFileProvider.overrideWithValue(file),
        pickPhotoProvider.overrideWithValue(pick ?? (_) async => _tall()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Column(children: [
            EditableAvatar(userId: 'me', name: 'Sam Stone'),
            PersonAvatar(userId: 'friend', name: 'Ana Bell'),
          ]),
        ),
      ),
    ));
    await settle(tester);
  }

  Future<void> choose(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(const ValueKey('edit-photo')));
    await settle(tester);
    await tester.tap(find.byKey(ValueKey(key)));
    await settle(tester);
  }

  testWidgets('choose a photo, frame it, save it: it replaces the initials', (tester) async {
    ImageSource? asked;
    await pump(tester, pick: (s) async {
      asked = s;
      return _tall();
    });
    expect(find.text('SS'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('edit-photo')));
    await settle(tester);
    expect(find.text('Only friends you accept can see it.'), findsOneWidget);
    expect(find.byKey(const ValueKey('photo-remove')), findsNothing, reason: 'nothing to remove yet');
    await tester.tap(find.byKey(const ValueKey('photo-library')));
    await settle(tester);
    expect(asked, ImageSource.gallery);
    await tester.tap(find.byKey(const ValueKey('photo-save')));
    await settle(tester);

    expect(find.byType(PhotoCropScreen), findsNothing);
    expect(find.text('SS'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    final saved = img.decodeJpg(store.photos['me']!)!;
    expect((saved.width, saved.height), (512, 512));
    expect(file.files['me'], store.photos['me'], reason: 'kept for offline');
    // 300 px of the 600, starting at 40 % of the spare height: 120–420.
    final top = saved.getPixel(256, 20), middle = saved.getPixel(256, 256), bottom = saved.getPixel(256, 505);
    expect(top.r > 200 && top.g < 60, isTrue);
    expect(middle.g > 200 && middle.r < 60, isTrue);
    expect(bottom.b > 200 && bottom.g < 60, isTrue);
  });

  testWidgets('remove goes back to the initials, here and on the server', (tester) async {
    final jpeg = await tester.runAsync(() async => squareJpeg(
        await decodeImageFromList(_tall()), const ui.Rect.fromLTWH(0, 0, 300, 300)));
    store.photos['me'] = file.files['me'] = jpeg!;
    await pump(tester);
    expect(find.text('SS'), findsNothing);
    await choose(tester, 'photo-remove');
    expect(find.text('SS'), findsOneWidget);
    expect(store.photos, isEmpty);
    expect(file.files, isEmpty);
  });

  testWidgets('offline: says so, keeps the photo being framed, and changes nothing', (tester) async {
    await pump(tester);
    await choose(tester, 'photo-camera');
    store.offline = true;
    await tester.tap(find.byKey(const ValueKey('photo-save')));
    await settle(tester);
    expect(find.textContaining("wasn't saved"), findsOneWidget);
    expect(find.byType(PhotoCropScreen), findsOneWidget);
    expect(file.files, isEmpty);
    store.offline = false;
    await tester.tap(find.byKey(const ValueKey('photo-save')));
    await settle(tester);
    expect(store.photos, contains('me'));
  });

  testWidgets('refused camera, unreadable file and cancel leave the screen usable', (tester) async {
    Object? result = PlatformException(code: 'camera_access_denied');
    await pump(tester, pick: (_) async {
      if (result case final Exception e) throw e;
      return result as Uint8List?;
    });
    await choose(tester, 'photo-camera');
    expect(find.textContaining('no access to the camera'), findsOneWidget);
    result = Uint8List.fromList([1, 2, 3]);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    await choose(tester, 'photo-library');
    expect(find.textContaining("can't be opened"), findsOneWidget);
    result = null;
    await choose(tester, 'photo-library');
    expect(find.byType(PhotoCropScreen), findsNothing);
    expect(find.text('SS'), findsOneWidget);
  });

  testWidgets('the saved photo shows offline; a photo changed elsewhere replaces it', (tester) async {
    final jpegs = await tester.runAsync(() async {
      final i = await decodeImageFromList(_tall());
      return [
        await squareJpeg(i, const ui.Rect.fromLTWH(0, 0, 200, 200)),
        await squareJpeg(i, const ui.Rect.fromLTWH(0, 400, 200, 200)),
      ];
    });
    file.files['me'] = jpegs![0];
    store.offline = true;
    await pump(tester);
    expect(find.text('SS'), findsNothing);
    expect(file.files['me'], jpegs[0]);

    await tester.pumpWidget(const SizedBox());
    store
      ..offline = false
      ..photos['me'] = jpegs[1]
      ..photos['friend'] = jpegs[0];
    await pump(tester);
    expect(file.files['me'], jpegs[1]);
    expect(find.text('AB'), findsNothing, reason: "a friend's photo shows too");
  });
}
