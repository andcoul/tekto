// T258 — the form check opens the front camera, and switching to the back keeps the rep count.
import 'dart:async';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart' hide CameraImageData;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:tekto/core/l10n/gen/app_localizations.dart';
import 'package:tekto/features/form_check/domain/form_check_free_try_service.dart';
import 'package:tekto/features/form_check/domain/form_check_gate.dart';
import 'package:tekto/features/form_check/ui/form_check_screen.dart';
import 'package:tekto/shared/services/form_check/form_check_service.dart';

CameraDescription _cam(String name, CameraLensDirection lens) =>
    CameraDescription(name: name, lensDirection: lens, sensorOrientation: 90);
final _back = _cam('back', CameraLensDirection.back), _front = _cam('front', CameraLensDirection.front);

class _FakeCameras extends CameraPlatform with MockPlatformInterfaceMixin {
  final opened = <String>[], closed = <int>[];

  @override
  Future<int> createCameraWithSettings(CameraDescription c, MediaSettings s) async {
    opened.add(c.name);
    return opened.length;
  }

  @override
  Future<void> initializeCamera(int id, {ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown}) async {}
  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int id) =>
      Stream.value(CameraInitializedEvent(id, 640, 480, ExposureMode.auto, false, FocusMode.auto, false));
  @override
  Stream<CameraErrorEvent> onCameraError(int id) => StreamController<CameraErrorEvent>().stream;
  @override
  Stream<CameraClosingEvent> onCameraClosing(int id) => const Stream.empty();
  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() => const Stream.empty();
  @override
  bool supportsImageStreaming() => true;
  @override
  Stream<Never> onStreamedFrameAvailable(int id, {CameraImageStreamOptions? options}) => const Stream.empty();
  @override
  Widget buildPreview(int id) => const SizedBox();
  @override
  Future<void> dispose(int id) async => closed.add(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeCameras fake;
  setUp(() {
    CameraPlatform.instance = fake = _FakeCameras();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('google_mlkit_pose_detector'), (_) async => null);
  });

  test('front camera first; the switch opens the back one and closes the front', () async {
    final service = FormCheckService(cameras: [_back, _front]);
    await service.startSession(liftKey: 'squat');
    expect(fake.opened, ['front']);
    expect(service.canSwitchCamera, isTrue);

    await service.switchCamera();
    expect(fake.opened, ['front', 'back']);
    expect(fake.closed, [1]);
    expect(service.isSessionActive, isTrue, reason: 'the set goes on: reps so far are kept');
    expect(service.lens, CameraLensDirection.back);
    await service.dispose();
    expect(fake.closed, [1, 2]);
  });

  test('one camera only: it is used, and there is nothing to switch to', () async {
    final service = FormCheckService(cameras: [_back]);
    await service.startSession(liftKey: 'squat');
    expect(fake.opened, ['back']);
    expect(service.canSwitchCamera, isFalse);
    await service.dispose();
  });

  test('leaving while the camera is switching leaves no camera on', () async {
    final service = FormCheckService(cameras: [_back, _front]);
    await service.startSession(liftKey: 'squat');
    await Future.wait([service.switchCamera(), service.dispose()]);
    expect(fake.closed.length, max(1, fake.opened.length));
    expect(service.cameraController, isNull);
  });

  testWidgets('on the screen: starts on the front camera, the button switches to the back', (tester) async {
    tester.view.physicalSize = const Size(1125, 2436);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        formCheckGateProvider
            .overrideWith((ref, slug) async => const FormCheckGate(liftKey: 'squat', access: FormCheckAccess.pro)),
        formCheckCamerasProvider.overrideWith((ref) async => [_back, _front]),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FormCheckScreen(exerciseSlug: 'goblet-squat'),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start form check'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(fake.opened, ['front']);
    final image = tester.getSize(find.byType(CameraPreview));
    expect(image.height / image.width, closeTo(640 / 480, 0.01), reason: 'not stretched');

    await tester.tap(find.byTooltip('Switch camera'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(fake.opened, ['front', 'back']);
    expect(find.byType(CameraPreview), findsOneWidget);

    // Finished without a rep: no score, back to the instructions.
    await tester.tap(find.text('Finish set'));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('No reps were counted', findRichText: true), findsOneWidget);
    expect(find.text('Start form check'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
