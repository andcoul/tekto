// Changing the profile photo (FR-053): take or choose one, frame it in the circle, save.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/tek.dart';
import '../../social/ui/social_widgets.dart';
import '../data/profile_photo.dart';

/// Opens the camera or the photo library; null when the user cancels. Replaced in tests.
final pickPhotoProvider = Provider<Future<Uint8List?> Function(ImageSource)>((ref) => (source) async {
      final file = await ImagePicker().pickImage(
          source: source,
          maxWidth: 2048,
          maxHeight: 2048,
          preferredCameraDevice: CameraDevice.front,
          requestFullMetadata: false);
      return file?.readAsBytes();
    });

/// The own avatar on the Profile tab. Tap it to change the photo.
class EditableAvatar extends ConsumerWidget {
  const EditableAvatar({super.key, required this.userId, required this.name, this.size = 88});
  final String userId, name;
  final double size;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final has = ref.read(profilePhotoProvider(userId)).value != null;
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ChoiceSheet(canRemove: has),
    );
    if (choice == null || !context.mounted) return;
    void say(String text) => messenger.showSnackBar(SnackBar(content: Text(text)));
    final photo = ref.read(profilePhotoProvider(userId).notifier);

    if (choice == _Choice.remove) {
      try {
        await photo.save(null);
      } on Object {
        say(l.photoSaveFailed);
      }
      return;
    }
    final Uint8List? bytes;
    try {
      bytes = await ref.read(pickPhotoProvider)(choice == _Choice.camera ? ImageSource.camera : ImageSource.gallery);
    } on PlatformException catch (e) {
      say(e.code.contains('denied') ? l.photoNoAccess : l.photoOpenFailed);
      return;
    } on Object {
      say(l.photoOpenFailed);
      return;
    }
    if (bytes == null) return;
    final ui.Image image;
    try {
      image = await decodeImageFromList(bytes);
    } on Object {
      say(l.photoOpenFailed);
      return;
    }
    await navigator.push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => PhotoCropScreen(image: image, onSave: (jpeg) => photo.save(jpeg)),
    ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context), c = context.c;
    // Kept alive while the picker and the crop screen are open.
    ref.listen(profilePhotoProvider(userId), (_, __) {});
    return Semantics(
      button: true,
      label: l.photoChange,
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('edit-photo'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _edit(context, ref),
        child: Stack(clipBehavior: Clip.none, children: [
          PersonAvatar(userId: userId, name: name, size: size),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration:
                  ShapeDecoration(color: c.tint, shape: SlantBorder(cut: 6, side: BorderSide(color: c.bg, width: 3))),
              child: TekIcon(TekIcons.cameraFill, size: 13, color: c.on),
            ),
          ),
        ]),
      ),
    );
  }
}

enum _Choice { camera, library, remove }

class _ChoiceSheet extends StatelessWidget {
  const _ChoiceSheet({required this.canRemove});
  final bool canRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SheetFrame(
      title: l.photoTitle,
      subtitle: l.photoWhoSees,
      child: TekGroup(children: [
        TekRow(
            key: const ValueKey('photo-camera'),
            icon: TekIcons.camera,
            title: l.photoTake,
            chevron: false,
            onTap: () => Navigator.pop(context, _Choice.camera)),
        TekRow(
            key: const ValueKey('photo-library'),
            icon: TekIcons.photoOnRectangle,
            title: l.photoChoose,
            chevron: false,
            onTap: () => Navigator.pop(context, _Choice.library)),
        if (canRemove)
          TekRow(
              key: const ValueKey('photo-remove'),
              icon: TekIcons.trash,
              title: l.photoRemove,
              color: context.c.bad,
              chevron: false,
              onTap: () => Navigator.pop(context, _Choice.remove)),
      ]),
    );
  }
}

/// Move and zoom the photo inside the circle. Takes over [image] and closes itself once saved.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key, required this.image, required this.onSave});
  final ui.Image image;
  final Future<void> Function(Uint8List jpeg) onSave;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  final _view = TransformationController();
  double _side = 0;
  bool _busy = false, _failed = false;

  double get _cover => _side / math.min(widget.image.width, widget.image.height);

  @override
  void dispose() {
    _view.dispose();
    widget.image.dispose();
    super.dispose();
  }

  void _layout(double side) {
    if (side == _side) return;
    _side = side;
    // Starts centred, a little higher on a tall photo: that is where faces are.
    final x = (widget.image.width * _cover - side) / 2, y = (widget.image.height * _cover - side) * 0.4;
    _view.value = Matrix4.translationValues(-x, -y, 0);
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final from = _view.toScene(Offset.zero) / _cover;
      final side = _side / _view.value.getMaxScaleOnAxis() / _cover;
      await widget.onSave(await squareJpeg(widget.image, Rect.fromLTWH(from.dx, from.dy, side, side)));
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context);
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Theme(
      data: AppTheme.hero,
      child: LightStatusBar(
        child: Scaffold(
          backgroundColor: heroDark,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
                child: Row(children: [
                  Expanded(
                    child: Semantics(
                        header: true,
                        child: Builder(builder: (context) => Text(l.photoFrame, style: context.t.headlineSmall))),
                  ),
                  RoundButton(
                      icon: TekIcons.xmark,
                      iconSize: 17,
                      label: l.closeLabel,
                      onPhoto: true,
                      onPressed: _busy ? null : () => Navigator.pop(context)),
                ]),
              ),
              Expanded(
                child: Center(
                  child: LayoutBuilder(builder: (context, box) {
                    _layout(math.min(math.min(box.maxWidth, box.maxHeight), 560));
                    return SizedBox.square(
                      dimension: _side,
                      child: Stack(fit: StackFit.expand, children: [
                        InteractiveViewer(
                          transformationController: _view,
                          constrained: false,
                          minScale: 1,
                          maxScale: 5,
                          child: RawImage(
                              image: widget.image,
                              width: widget.image.width * _cover,
                              height: widget.image.height * _cover,
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.medium),
                        ),
                        const IgnorePointer(child: CustomPaint(painter: _CirclePainter())),
                      ]),
                    );
                  }),
                ),
              ),
              // Here and not in a snack bar, which would cover the button to try again.
              if (_failed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Semantics(
                    liveRegion: true,
                    child: Builder(
                      builder: (context) => Text(l.photoSaveFailed,
                          textAlign: TextAlign.center, style: context.t.bodyMedium!.copyWith(color: context.c.bad)),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: ElevatedButton(
                  key: const ValueKey('photo-save'),
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(l.photoUse),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Darkens what will not be seen.
class _CirclePainter extends CustomPainter {
  const _CirclePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide / 2 - 1);
    canvas
      ..drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(Offset.zero & size)
            ..addOval(r),
          Paint()..color = const Color(0xCC07090B))
      ..drawOval(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = const Color(0x99FFFFFF));
  }

  @override
  bool shouldRepaint(_CirclePainter old) => false;
}
