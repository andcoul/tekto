import 'dart:typed_data';

import 'package:tekto/features/profile/data/profile_photo.dart';

/// Photos in memory; [offline] makes every call fail.
class FakePhotoStore implements PhotoStore {
  FakePhotoStore([Map<String, Uint8List>? photos]) : photos = photos ?? {};
  final Map<String, Uint8List> photos;
  bool offline = false;

  void _check() {
    if (offline) throw StateError('offline');
  }

  @override
  Future<Uint8List?> download(String userId) async {
    _check();
    return photos[userId];
  }

  @override
  Future<void> upload(String userId, Uint8List jpeg) async {
    _check();
    photos[userId] = jpeg;
  }

  @override
  Future<void> remove(String userId) async {
    _check();
    photos.remove(userId);
  }
}

class FakePhotoFile implements PhotoFile {
  final Map<String, Uint8List> files = {};

  @override
  Future<Uint8List?> read(String userId) async => files[userId];

  @override
  Future<void> write(String userId, Uint8List? jpeg) async =>
      jpeg == null ? files.remove(userId) : files[userId] = jpeg;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
