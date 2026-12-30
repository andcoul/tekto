// T028 — Pro-only downloads; rows recorded only after the file exists.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/features/library/data/video_download_service.dart';
import 'package:tekto/shared/models/exercise_model.dart';
import 'package:tekto/shared/services/local_db/database.dart';

void main() {
  late AppDatabase db;
  late Directory dir;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dir = await Directory.systemTemp.createTemp('tekto_videos');
  });
  tearDown(() async {
    await db.close().timeout(const Duration(seconds: 5), onTimeout: () {});
    await dir.delete(recursive: true);
  });

  VideoDownloadService service({Set<String> failing = const {}}) => VideoDownloadService(
        db: db,
        fetchUrls: (_) async => [
          {
            'exercise_slug': 'push-up',
            'download_url_front': 'https://dl/push-up.mp4',
            'captions': {'en': 'https://c/en.vtt', 'fr': 'https://c/fr.vtt'}
          },
          {'exercise_slug': 'broken', 'download_url_front': 'https://dl/broken.mp4', 'captions': <String, String>{}},
        ],
        download: (url, path, _) async {
          if (failing.any(url.contains)) throw const HttpException('failed');
          await File(path).writeAsString('bytes of $url');
        },
        storageDir: () async => dir,
      );

  test('free users cannot download', () {
    expect(service().downloadPlanVideos('plan', isPro: false).toList(), throwsA(isA<ProRequiredException>()));
  });

  test('Pro: downloads video + captions and records them; failed videos are not recorded', () async {
    final events = await service(failing: {'broken'}).downloadPlanVideos('plan', isPro: true).toList();
    expect(events.where((e) => e.status == DownloadStatus.done).map((e) => e.exerciseSlug), ['push-up']);
    expect(events.where((e) => e.status == DownloadStatus.error).map((e) => e.exerciseSlug), ['broken']);

    final pushUp = await service().getDownload('push-up');
    expect(pushUp!.localPath, '${dir.path}/push-up.mp4');
    expect(File(pushUp.localPath).existsSync(), isTrue);
    expect(pushUp.captions.keys, containsAll(['en', 'fr']));
    expect(await service().getDownload('broken'), isNull);
  });

  test('a failed caption download keeps the video', () async {
    final events = await service(failing: {'fr.vtt'}).downloadPlanVideos('plan', isPro: true).toList();
    expect(events.any((e) => e.exerciseSlug == 'push-up' && e.status == DownloadStatus.done), isTrue);
    expect((await service().getDownload('push-up'))!.captions.keys, ['en']);
  });

  group('one exercise of the library', () {
    const pushUp = ExerciseModel(
      slug: 'push-up', nameEn: 'Push-up', nameFr: 'Pompe', equipment: ['bodyweight'], //
      musclePrimary: ['chest'], muscleSecondary: [], cuesEn: [], cuesFr: [], commonMistakesEn: [],
      commonMistakesFr: [], formCheckSupported: false,
      videoFrontUrl: 'https://dl/push-up.mp4', captionsEnUrl: 'https://c/en.vtt', //
    );

    test('is saved with its captions, and removing it deletes the files too', () async {
      await service().downloadExercise(pushUp, isPro: true);
      final saved = (await service().getDownload('push-up'))!;
      expect(File(saved.localPath).existsSync(), isTrue);
      expect(saved.captions.keys, ['en']);
      expect(await service().watchDownloads().first, {'push-up'});

      await service().removeDownload('push-up');
      expect(await service().getDownload('push-up'), isNull);
      expect(dir.listSync(), isEmpty);
      await service().removeDownload('push-up'); // nothing left: no error
    });

    test('is Pro only, and a failed download is not recorded', () async {
      await expectLater(service().downloadExercise(pushUp, isPro: false), throwsA(isA<ProRequiredException>()));
      await expectLater(
          service(failing: {'push-up'}).downloadExercise(pushUp, isPro: true), throwsA(isA<HttpException>()));
      expect(await service().getDownload('push-up'), isNull);
    });
  });
}
