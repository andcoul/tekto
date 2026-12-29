// Profile photo (FR-053): one small JPEG per user in the private `avatars` bucket (migration 022).
// The owner writes it, accepted friends read it. The own photo is also kept on the device, so it
// shows offline.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/di/providers.dart';

abstract class PhotoStore {
  /// Null when the user has no photo, or it may not be seen.
  Future<Uint8List?> download(String userId);
  Future<void> upload(String userId, Uint8List jpeg);
  Future<void> remove(String userId);
}

class SupabasePhotoStore implements PhotoStore {
  StorageFileApi get _bucket => Supabase.instance.client.storage.from('avatars');
  String _path(String userId) => '$userId/avatar.jpg';

  @override
  Future<Uint8List?> download(String userId) async {
    try {
      return await _bucket.download(_path(userId));
    } on StorageException catch (e) {
      if (e.statusCode == '404' || e.message.toLowerCase().contains('not found')) return null;
      rethrow;
    }
  }

  @override
  Future<void> upload(String userId, Uint8List jpeg) => _bucket.uploadBinary(_path(userId), jpeg,
      fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true, cacheControl: '0'));

  @override
  Future<void> remove(String userId) => _bucket.remove([_path(userId)]);
}

final photoStoreProvider = Provider<PhotoStore>((ref) => SupabasePhotoStore());

/// The own photo on the device.
class PhotoFile {
  const PhotoFile();

  Future<File> _file(String userId) async =>
      File('${(await getApplicationSupportDirectory()).path}/profile_photo_$userId.jpg');

  Future<Uint8List?> read(String userId) async {
    final f = await _file(userId);
    return await f.exists() ? f.readAsBytes() : null;
  }

  Future<void> write(String userId, Uint8List? jpeg) async {
    final f = await _file(userId);
    if (jpeg != null) {
      await f.writeAsBytes(jpeg, flush: true);
    } else if (await f.exists()) {
      await f.delete();
    }
  }
}

final photoFileProvider = Provider<PhotoFile>((ref) => const PhotoFile());

/// A user's photo, or null (their initials show instead). Kept once loaded; after a failed load
/// the next screen that needs it tries again.
final profilePhotoProvider = AsyncNotifierProvider.autoDispose
    .family<ProfilePhoto, Uint8List?, String>(ProfilePhoto.new, retry: (_, __) => null);

class ProfilePhoto extends AsyncNotifier<Uint8List?> {
  ProfilePhoto(this.userId);
  final String userId;
  bool _changed = false;

  @override
  Future<Uint8List?> build() async {
    _changed = false;
    final own = userId == ref.watch(currentUserIdProvider);
    final store = ref.watch(photoStoreProvider);
    if (own) {
      final saved = await _saved();
      if (saved != null) {
        unawaited(_refresh(store));
        return saved;
      }
    }
    final photo = await store.download(userId);
    if (!ref.mounted) return photo;
    if (own && photo != null) await _keep(photo);
    if (ref.mounted) ref.keepAlive();
    return photo;
  }

  /// Another device may have changed the own photo.
  Future<void> _refresh(PhotoStore store) async {
    try {
      final photo = await store.download(userId);
      if (!ref.mounted || _changed) return;
      await _keep(photo);
      if (!ref.mounted || _changed) return;
      state = AsyncData(photo);
      ref.keepAlive();
    } on Object {
      // Offline: the photo on the device stays.
    }
  }

  Future<Uint8List?> _saved() async {
    try {
      return await ref.read(photoFileProvider).read(userId);
    } on Object {
      return null;
    }
  }

  Future<void> _keep(Uint8List? jpeg) async {
    try {
      await ref.read(photoFileProvider).write(userId, jpeg);
    } on Object {
      // Only the offline copy is missing.
    }
  }

  /// Saves [jpeg], or removes the photo with null. Throws when the server cannot be reached, and
  /// then nothing has changed.
  Future<void> save(Uint8List? jpeg) async {
    final store = ref.read(photoStoreProvider);
    await (jpeg == null ? store.remove(userId) : store.upload(userId, jpeg));
    if (!ref.mounted) return;
    _changed = true;
    state = AsyncData(jpeg);
    await _keep(jpeg);
  }
}

/// The square [src] of [photo] as a 512 px JPEG. It is drawn anew, so the place and the camera
/// stored in the original file are never uploaded.
Future<Uint8List> squareJpeg(ui.Image photo, ui.Rect src, {int size = 512}) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
    ..drawImageRect(photo, src, ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.high);
  final picture = recorder.endRecording();
  final small = await picture.toImage(size, size);
  picture.dispose();
  final rgba = await small.toByteData();
  small.dispose();
  return compute(_encode, (rgba!.buffer.asUint8List(), size));
}

Uint8List _encode((Uint8List, int) p) => img.encodeJpg(
    img.Image.fromBytes(width: p.$2, height: p.$2, bytes: p.$1.buffer, numChannels: 4),
    quality: 86);
