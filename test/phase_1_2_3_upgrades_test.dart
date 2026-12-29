import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:archive/archive.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:zad_almumin/core/error/exceptions/app_exceptions.dart';
import 'package:zad_almumin/core/error/failure/failure.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/packages/location_detector/location_detector.dart';
import 'package:zad_almumin/core/services/app_backup_service.dart';
import 'package:zad_almumin/core/services/files_service.dart';
import 'package:zad_almumin/core/services/offline_cities_catalog.dart';
import 'package:zad_almumin/core/utils/api/consumer/http_consumer.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/features/khatmah/data/datasources/khatmah_local_data_source.dart';
import 'package:zad_almumin/features/khatmah/domain/entities/khatmah_plan.dart';
import 'package:zad_almumin/features/khatmah/presentation/cubit/khatmah_cubit.dart';
import 'package:zad_almumin/features/pray_times/data/models/praies_in_day_model.dart';
import 'package:zad_almumin/features/pray_times/domain/repositories/i_pray_times_repository.dart';
import 'package:zad_almumin/features/pray_times/domain/usecases/get_pray_time_use_case.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';
import 'package:zad_almumin/features/quran/data/models/marked_page.dart';

class _MemStorage implements ILocalStorage {
  final Map<String, dynamic> data = {};

  @override
  bool hasData(String key) => data.containsKey(key) && data[key] != null;

  @override
  T? read<T>(String key) {
    final val = data[key];
    return val is T ? val : null;
  }

  @override
  Future<void> write(String key, dynamic value) async {
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }
}

class _FakeLocationDetector implements ILocationDetector {
  @override
  void clearCachedPosition() {}

  @override
  Future<LocationPermissionStatus> checkPermissionStatus() async =>
      const LocationPermissionStatus(
        serviceEnabled: false,
        permissionGranted: false,
        deniedForever: false,
      );

  @override
  Future<Position?> get currentPosition async => null;

  @override
  Future<LocationPermissionStatus> requestPermissionOrOpenSettings() =>
      checkPermissionStatus();
}

class _UnusedPrayRepo implements IPrayTimesRepository {
  @override
  Future<Either<Failure, PraiesInDayModel>> getPrayTime(
    Position position,
    DateTime date, {
    CalculationMethod method = CalculationMethod.muslim_world_league,
    Madhab madhab = Madhab.shafi,
  }) async =>
      throw StateError('Should not call remote API when calculating on-device!');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 1 — FilesService Zip-Slip & Archive Cleanup', () {
    test('extracts valid zip safely and deletes source archive', () async {
      final tmp = await Directory.systemTemp.createTemp('zad_zip_ok_');
      try {
        final archive = Archive()
          ..addFile(ArchiveFile('001001.mp3', 5, [1, 2, 3, 4, 5]));
        final zipBytes = ZipEncoder().encode(archive)!;
        final zipPath = p.join(tmp.path, '001.zip');
        await File(zipPath).writeAsBytes(zipBytes, flush: true);

        await FilesService.extractZipArchive(zipPath);

        expect(await File(p.join(tmp.path, '001001.mp3')).exists(), isTrue);
        expect(await File(zipPath).exists(), isFalse);
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('rejects Zip-Slip path traversal entry strictly', () async {
      final tmp = await Directory.systemTemp.createTemp('zad_zip_slip_');
      try {
        final archive = Archive()
          ..addFile(ArchiveFile('../evil.txt', 4, utf8.encode('pwn!')));
        final zipBytes = ZipEncoder().encode(archive)!;
        final zipPath = p.join(tmp.path, 'evil.zip');
        await File(zipPath).writeAsBytes(zipBytes, flush: true);

        await expectLater(
          FilesService.extractZipArchive(zipPath),
          throwsA(isA<FormatException>()),
        );
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });

  group('Phase 1 — HttpConsumer Hardening', () {
    test('merges query params, uses PUT verb, and rejects non-2xx', () async {
      String? capturedMethod;
      Uri? capturedUri;

      final client = MockClient((req) async {
        capturedMethod = req.method;
        capturedUri = req.url;
        if (req.url.path == '/fail') {
          return http.Response('err', 500);
        }
        return http.Response('{"ok":true}', 200);
      });

      final consumer = HttpConsumer(client: client);
      final res = await consumer.put(
        'https://example.com/item',
        params: {'a': 1},
        body: {'k': 'v'},
      );
      expect(capturedMethod, 'PUT');
      expect(capturedUri?.queryParameters['a'], '1');
      expect(res['ok'], isTrue);

      expect(
        () => consumer.get('https://example.com/fail', convertToJson: true),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('Phase 3 — OfflineCitiesCatalog & On-Device PrayTimesCubit', () {
    test('searches cities accurately in AR (no diacritics), EN, and TR', () {
      expect(OfflineCitiesCatalog.search('اسطنبول').first.id, 'istanbul');
      expect(OfflineCitiesCatalog.search('İstanbul').first.id, 'istanbul');
      expect(OfflineCitiesCatalog.search('Damascus').first.id, 'damascus');
      expect(OfflineCitiesCatalog.search('الشام'), isEmpty); // country/name match
      expect(OfflineCitiesCatalog.search('سوريا').length, greaterThanOrEqualTo(5));
      expect(OfflineCitiesCatalog.search('القدس').first.id, 'jerusalem');
    });

    test('calculates prayer times 100% locally for manual city without API', () async {
      final storage = _MemStorage();
      final cubit = PrayTimesCubit(
        locationDetector: _FakeLocationDetector(),
        getPrayTimeseCase: GetPrayTimeUseCase(prayTimesRepository: _UnusedPrayRepo()),
        localStorage: storage,
      );

      final istanbul = OfflineCitiesCatalog.findById('istanbul')!;
      await cubit.setManualCity(istanbul);

      expect(cubit.selectedManualCity?.id, 'istanbul');
      expect(cubit.state.errorMessage, isEmpty);
      expect(cubit.state.currentDayPrayDetailesModel.fajrTimeModel.time.hour, inInclusiveRange(2, 8));
      await cubit.close();
    });
  });

  group('Phase 3 — Multi-Color Bookmarks', () {
    test('serializes category and keeps legacy JSON backward compatible', () {
      final legacy = MarkedPage.fromJson({
        'pageNumber': 12,
        'juz': 1,
        'surahName': 'البقرة',
        'isMarked': true,
      });
      expect(legacy.category, BookmarkCategory.general);

      final khatmah = MarkedPage(
        pageNumber: 42,
        juz: 3,
        surahName: 'البقرة',
        isMarked: true,
        category: BookmarkCategory.khatmah,
      );
      final roundTrip = MarkedPage.fromJson(khatmah.toJson());
      expect(roundTrip.category, BookmarkCategory.khatmah);
      expect(roundTrip.pageNumber, 42);
    });
  });

  group('Phase 3 — Auto-Tracking Khatmah', () {
    test('advances forward dwell window and respects toggle', () async {
      final storage = _MemStorage();
      final cubit = KhatmahCubit(dataSource: KhatmahLocalDataSource(localStorage: storage));
      await cubit.startPlan(dailyPages: 10, startPage: 1);

      expect(await cubit.autoTrackPageVisited(3), isTrue);
      expect(cubit.state.plan.lastCompletedPage, 3);

      // Jumping far ahead (e.g. checking a reference page) must NOT overwrite Khatmah.
      expect(await cubit.autoTrackPageVisited(120), isFalse);
      expect(cubit.state.plan.lastCompletedPage, 3);

      // Disabling auto-track prevents updates.
      await cubit.setAutoTrackReading(false);
      expect(await cubit.autoTrackPageVisited(4), isFalse);
      expect(cubit.state.plan.lastCompletedPage, 3);

      await cubit.close();
    });
  });

  group('Phase 3 — Accountless Backup & Restore (SHA-256)', () {
    test('round-trips backup and rejects tampered payloads', () async {
      final sourceStorage = _MemStorage();
      await sourceStorage.write(AppStorageKeys.selectedRiwayah, 'warsh_nafi');
      await sourceStorage.write(
        AppStorageKeys.khatmahPlan,
        const KhatmahPlan(isActive: true, dailyPages: 8, lastCompletedPage: 55).toJson(),
      );
      await sourceStorage.write(AppStorageKeys.markedPages, [
        MarkedPage(
          pageNumber: 55,
          juz: 3,
          surahName: 'آل عمران',
          isMarked: true,
          category: BookmarkCategory.hifz,
        ).toJson(),
      ]);

      final exporter = AppBackupService(localStorage: sourceStorage);
      final jsonStr = await exporter.exportBackupJson();

      final targetStorage = _MemStorage();
      final restorer = AppBackupService(localStorage: targetStorage);
      final preview = restorer.parseAndVerify(jsonStr);
      expect(preview, isNotNull);
      expect(preview!.khatmahPage, 55);
      expect(preview.bookmarksCount, 1);

      await restorer.restoreFromPreview(preview);
      expect(targetStorage.read<String>(AppStorageKeys.selectedRiwayah), 'warsh_nafi');

      // Tamper with payload data without updating sha256 -> must fail verification.
      final tampered = jsonStr.replaceFirst('warsh_nafi', 'hafs_asim');
      expect(restorer.parseAndVerify(tampered), isNull);
    });
  });
}
