import 'dart:convert';
import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import 'package:zad_almumin/core/extentions/enum_extentions.dart';
import 'package:zad_almumin/core/packages/audio_manager/audio_player.dart';
import 'package:zad_almumin/core/services/hijri_calendar_service.dart';
import 'package:zad_almumin/core/services/mp3quran_timing_service.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/core/services/offline_prayer_calendar_builder.dart';
import 'package:zad_almumin/core/services/prayer_auto_mute_config.dart';
import 'package:zad_almumin/core/services/prayer_bar_helper.dart';
import 'package:zad_almumin/core/utils/api/adhan/adhan_api.dart';
import 'package:zad_almumin/core/utils/api/ayah/ayah_api.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/pray_times/data/models/praies_in_day_model.dart';
import 'package:zad_almumin/features/pray_times/data/models/time.dart';
import 'package:zad_almumin/features/qiraat_guide/qiraat_guide.dart';
import 'package:zad_almumin/features/quran/data/datasources/mushaf_qiraat_data_source.dart';
import 'package:zad_almumin/features/quran/data/models/ayah.dart';
import 'package:zad_almumin/features/quran/domain/entities/mushaf_page_layout.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mushaf_lines/qiraat_diff_highlighter.dart';

void main() {
  group('Quran Extensions & Bug Regression Tests', () {
    test('isBasmalah matches standalone basmalah and rejects An-Naml 27:30', () {
      expect('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'.isBasmalah, isTrue);
      expect('  بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ  '.isBasmalah, isTrue);
      expect(
        'إِنَّهُ مِن سُلَيْمَٰنَ وَإِنَّهُ بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'.isBasmalah,
        isFalse,
      );
    });

    test('Ayah.fromJson correctly parses haveSajda bool and sajda Map object', () {
      final ayahBool = Ayah.fromJson({
        'numberInQuran': 1160,
        'numberInSurah': 206,
        'text': 'إِنَّ ٱلَّذِينَ عِندَ رَبِّكَ',
        'juz': 9,
        'page': 176,
        'haveSajda': true,
        'surahNumber': 7,
      });
      expect(ayahBool.haveSajda, isTrue);

      final ayahMap = Ayah.fromJson({
        'number': 1160,
        'numberInSurah': 206,
        'text': 'إِنَّ ٱلَّذِينَ عِندَ رَبِّكَ',
        'juz': 9,
        'page': 176,
        'sajda': {'id': 1, 'recommended': true, 'obligatory': false},
        'surahNumber': 7,
      });
      expect(ayahMap.haveSajda, isTrue);
    });

    test('All 114 surahs and 604 page-first-ayahs in unified SQLite parse cleanly', () async {
      final res = await Process.run('python', [
        '-c',
        "import sqlite3, json; c=sqlite3.connect('assets/database/quran/mushaf_qiraat.db'); "
            "surahs=c.execute('SELECT COUNT(DISTINCT surah_number) FROM quran_ayahs').fetchone()[0]; "
            "sajdas=c.execute('SELECT COUNT(*) FROM quran_ayahs WHERE have_sajda=1').fetchone()[0]; "
            "juzs=c.execute('SELECT COUNT(DISTINCT juz) FROM page_first_ayahs').fetchone()[0]; "
            "bad=c.execute('SELECT COUNT(*) FROM page_first_ayahs WHERE page<=0').fetchone()[0]; "
            "print(json.dumps({'surahs': surahs, 'sajdas': sajdas, 'juzs': juzs, 'bad': bad}))",
      ]);
      expect(res.exitCode, 0, reason: '${res.stderr}');
      final data = json.decode(res.stdout.toString().trim()) as Map<String, dynamic>;
      expect(data['surahs'], 114);
      expect(data['sajdas'] as int, greaterThanOrEqualTo(14));
      expect(data['juzs'], 30);
      expect(data['bad'], 0);
    });

    test('AyahApi builds valid HTTPS URLs without double slashes', () {
      final api = AyahApi();
      final ayahUrl = api.getAyahDownloadUrl(1, 1, QuranReader.alafasi);
      final zipUrl = api.getSurahZipDownloadUrl(1, QuranReader.warshAbdulBasit);

      expect(ayahUrl.startsWith('https://'), isTrue);
      expect(ayahUrl.endsWith('/001001.mp3'), isTrue);
      expect(zipUrl.startsWith('https://'), isTrue);
      expect(zipUrl.contains('//zips'), isFalse);
      expect(zipUrl.endsWith('/zips/001.zip'), isTrue);
    });
  });

  group('Prayer Times Offline & Fajr Regression Tests', () {
    test('PraiesInDayModel.fromJson reads Fajr instead of Imsak', () {
      final model = PraiesInDayModel.fromJson({
        'data': {
          'date': {
            'gregorian': {
              'date': '19-12-2026',
              'weekday': {'en': 'Saturday'},
            },
            'hijri': {'date': '09-07-1448'},
          },
          'timings': {
            'Imsak': '05:10 (+03)',
            'Fajr': '05:20 (+03)',
            'Sunrise': '06:45 (+03)',
            'Dhuhr': '12:25 (+03)',
            'Asr': '15:35 (+03)',
            'Maghrib': '17:58 (+03)',
            'Isha': '19:28 (+03)',
          },
        },
      });
      expect(model.fajrTime, '05:20');
      expect(model.sunTime, '06:45');
      expect(model.ishaTime, '19:28');
    });

    test('PraiesInDayModel.fromOfflineCalculation computes valid Makkah times offline', () {
      final model = PraiesInDayModel.fromOfflineCalculation(
        latitude: 21.4225,
        longitude: 39.8262,
        date: DateTime(2026, 12, 19),
      );
      expect(model.fajrTime, matches(RegExp(r'^\d{2}:\d{2}$')));
      expect(model.duhrTime, matches(RegExp(r'^\d{2}:\d{2}$')));
      expect(model.ishaTime, matches(RegExp(r'^\d{2}:\d{2}$')));
      expect(model.hijriDate, isNotEmpty);
    });

    test('PraiesInDayModel.fromOfflineCalculation honors custom CalculationMethod and Madhab', () {
      final shafi = PraiesInDayModel.fromOfflineCalculation(
        latitude: 41.0082,
        longitude: 28.9784,
        date: DateTime(2026, 6, 15),
        method: CalculationMethod.turkey,
        madhab: Madhab.shafi,
      );
      final hanafi = PraiesInDayModel.fromOfflineCalculation(
        latitude: 41.0082,
        longitude: 28.9784,
        date: DateTime(2026, 6, 15),
        method: CalculationMethod.turkey,
        madhab: Madhab.hanafi,
      );
      expect(shafi.asrTime, isNot(equals(hanafi.asrTime)));
    });

    test('PrayerBarHelper formats Hijri date into Arabic month name and digits', () {
      expect(PrayerBarHelper.formatArabicHijriDate('09-07-1448'), '٩ رجب ١٤٤٨ هـ');
      expect(PrayerBarHelper.formatArabicHijriDate('01-09-1448'), '١ رمضان ١٤٤٨ هـ');
    });

    test('PraiesInDayModel.withMinuteOffsets shifts times cleanly across hour boundaries', () {
      final base = PraiesInDayModel(
        gregorianDate: '19-12-2026',
        hijriDate: '09-07-1448',
        fajrTime: '05:02',
        sunTime: '06:45',
        duhrTime: '12:30',
        asrTime: '15:58',
        maghribTime: '17:58',
        ishaTime: '19:00',
        dayName: 'Saturday',
      );
      final shifted = base.withMinuteOffsets(
        fajrOffset: -5,
        duhrOffset: 3,
        asrOffset: 4,
        maghribOffset: 5,
        ishaOffset: -2,
      );
      expect(shifted.fajrTime, '04:57');
      expect(shifted.duhrTime, '12:33');
      expect(shifted.asrTime, '16:02');
      expect(shifted.maghribTime, '18:03');
      expect(shifted.ishaTime, '18:58');
    });
  });

  group('Qiraat & Hafs vs Shubah Comparison Engine Tests', () {
    test('RiwayahCatalog resolves Hafs and Shubah profiles and counterparts', () {
      expect(RiwayahCatalog.hafs.counterpart, QiraahRiwayah.shubahAsim);
      expect(RiwayahCatalog.shubah.counterpart, QiraahRiwayah.hafsAsim);
      expect(RiwayahCatalog.fromStorageKey('shubah_asim'), QiraahRiwayah.shubahAsim);
      expect(RiwayahCatalog.fromStorageKey('unknown'), QiraahRiwayah.hafsAsim);
    });

    test('MushafWord returns exact Hafs/Shubah text and detects diffs bidirectionally', () {
      const diffWord = MushafWord(
        id: 1,
        page: 13,
        lineNumber: 9,
        positionInLine: 4,
        surahNumber: 2,
        ayahNumber: 85,
        wordIndexInAyah: 10,
        isAyahEnd: false,
        hafsText: 'تَعۡمَلُونَ',
        shubahText: 'يَعۡمَلُونَ',
        diffCategory: WordDiffCategory.letters,
      );

      expect(diffWord.hasDiffBetweenHafsAndShubah, isTrue);
      expect(diffWord.textFor(QiraahRiwayah.hafsAsim), 'تَعۡمَلُونَ');
      expect(diffWord.textFor(QiraahRiwayah.shubahAsim), 'يَعۡمَلُونَ');
      expect(diffWord.counterpartTextFor(QiraahRiwayah.hafsAsim), 'يَعۡمَلُونَ');
      expect(diffWord.counterpartTextFor(QiraahRiwayah.shubahAsim), 'تَعۡمَلُونَ');

      const sameWord = MushafWord(
        id: 2,
        page: 1,
        lineNumber: 2,
        positionInLine: 0,
        surahNumber: 1,
        ayahNumber: 1,
        wordIndexInAyah: 0,
        isAyahEnd: false,
        hafsText: 'بِسۡمِ',
      );
      expect(sameWord.hasDiffBetweenHafsAndShubah, isFalse);
      expect(sameWord.textFor(QiraahRiwayah.shubahAsim), 'بِسۡمِ');
    });

    test('QiraatRulesLocalDataSource exposes Imam Asim pair and Shu\'bah rules', () {
      final source = QiraatRulesLocalDataSource();
      final pairs = source.getQariPairs();
      final asim = pairs.firstWhere((p) => p.id == 'asim');
      final rules = source.getPrinciplesForQari('asim');

      expect(asim.isAvailable, isTrue);
      expect(asim.primaryRiwayah, QiraahRiwayah.hafsAsim);
      expect(asim.secondaryRiwayah, QiraahRiwayah.shubahAsim);
      expect(rules.length, greaterThanOrEqualTo(6));
    });

    test('QuranReaders filter strictly by active Riwayah and all have exact millisecond ayah timing', () {
      final shubahReaders = QuranReadersExtentions.readersForRiwayah(QiraahRiwayah.shubahAsim);
      final hafsReaders = QuranReadersExtentions.readersForRiwayah(QiraahRiwayah.hafsAsim);

      expect(shubahReaders.length, 3);
      expect(shubahReaders.every((r) => r.isSurahLevelAudio), isTrue);
      expect(shubahReaders.every(Mp3QuranTimingService.hasExactAyahTiming), isTrue);
      expect(hafsReaders.any((r) => r.isSurahLevelAudio), isFalse);
      expect(hafsReaders.every(Mp3QuranTimingService.hasExactAyahTiming), isTrue);

      final api = AyahApi();
      expect(
        api.getSurahStreamUrl(1, QuranReader.shubahAlHudhaifi),
        'https://cdn.mp3quran.net/audio/ali-hudhaifi/r3/001.mp3',
      );
      for (final reader in shubahReaders) {
        final u1 = api.getSurahStreamUrl(1, reader);
        final u114 = api.getSurahStreamUrl(114, reader);
        expect(u1.startsWith('https://') && u1.endsWith('.mp3'), isTrue);
        expect(u114.startsWith('https://') && u114.endsWith('114.mp3'), isTrue);
      }
    });

    test('MushafQiraatDataSource.normalizeArabicQuery strips tashkil and normalizes letters', () {
      expect(
        MushafQiraatDataSource.normalizeArabicQuery('إِنَّ الصَّلَاةَ تَنْهَىٰ'),
        'ان الصلاه تنهي',
      );
      expect(
        MushafQiraatDataSource.normalizeArabicQuery('  الْحَمْدُ لِلَّهِ، رَبِّ الْعَالَمِينَ! '),
        'الحمد لله رب العالمين',
      );
      expect(File('assets/database/quran/mushaf_qiraat.db').existsSync(), isTrue);
    });

    test('QiraatDiffHighlighter isolates differing words without highlighting ayah numbers', () {
      const hafs = 'وَمَا ٱللَّهُ بِغَٰفِلٍ عَمَّا تَعۡمَلُونَ\u00A0٨٥';
      const shubah = 'وَمَا ٱللَّهُ بِغَٰفِلٍ عَمَّا يَعۡمَلُونَ\u00A0٨٥';

      final pairs = QiraatDiffHighlighter.extractDiffPairs(hafs, shubah);
      expect(pairs.length, 1);
      expect(pairs.first.firstWord, 'تَعۡمَلُونَ');
      expect(pairs.first.secondWord, 'يَعۡمَلُونَ');

      final tokensA = QiraatDiffHighlighter.tokenize(hafs);
      final tokensB = QiraatDiffHighlighter.tokenize(shubah);
      final indices = QiraatDiffHighlighter.computeDiffIndices(tokensA, tokensB);
      expect(indices.firstDiffIndices, {4});
      expect(indices.secondDiffIndices, {4});
      expect(tokensA[5], '٨٥');
    });

    test('HijriCalendarService converts dates round-trip and schedules White Days reminders', () {
      final sample = DateTime(2026, 3, 1);
      final hijri = HijriCalendarService.gregorianToHijri(sample);
      expect(hijri.year, greaterThanOrEqualTo(1447));
      expect(hijri.month, inInclusiveRange(1, 12));
      expect(hijri.day, inInclusiveRange(1, 30));

      final back = HijriCalendarService.hijriToGregorian(hijri.year, hijri.month, hijri.day);
      expect((back.difference(sample).inDays).abs(), lessThanOrEqualTo(1));

      final reminders = HijriCalendarService.upcomingWhiteDaysReminders(
        DateTime(2026, 3, 1, 10, 0),
        hour: 20,
        minute: 0,
        count: 3,
      );
      expect(reminders.length, 3);
      for (final r in reminders) {
        expect(r.fastingHijriDay.isWhiteDay, isTrue);
        expect(r.fireAt.hour, 20);
        expect(r.fireAt.isAfter(DateTime(2026, 3, 1, 10, 0)), isTrue);
      }
    });

    test('MushafQiraatState memorization mode masks words cleanly and honors reveal keys', () {
      const w1 = MushafWord(
        id: 1,
        page: 1,
        lineNumber: 2,
        positionInLine: 1,
        surahNumber: 1,
        ayahNumber: 2,
        wordIndexInAyah: 1,
        isAyahEnd: false,
        hafsText: 'ٱلۡحَمۡدُ',
      );
      const w2 = MushafWord(
        id: 2,
        page: 1,
        lineNumber: 2,
        positionInLine: 2,
        surahNumber: 1,
        ayahNumber: 2,
        wordIndexInAyah: 2,
        isAyahEnd: false,
        hafsText: 'لِلَّهِ',
      );
      const endMarker = MushafWord(
        id: 3,
        page: 1,
        lineNumber: 2,
        positionInLine: 3,
        surahNumber: 1,
        ayahNumber: 2,
        wordIndexInAyah: 3,
        isAyahEnd: true,
        hafsText: '٢',
      );

      final offState = MushafQiraatState.initial();
      expect(offState.isMemorizationActive, isFalse);
      expect(offState.isWordMasked(w1), isFalse);
      expect(offState.isWordMasked(w2), isFalse);

      // Binary Hifz mode: hideAllWords hides every word of each ayah including the first word; only ayah-end marker stays visible.
      final hideAll = offState.copyWith(
        memorizationMode: MemorizationMaskMode.hideAllWords,
      );
      expect(hideAll.isMemorizationActive, isTrue);
      expect(hideAll.isWordMasked(w1), isTrue);
      expect(hideAll.isWordMasked(w2), isTrue);
      expect(hideAll.isWordMasked(endMarker), isFalse);

      // Tapping any word (or the ayah-end marker) reveals the full ayah.
      final revealedAll = hideAll.copyWith(
        revealedMemorizationKeys: {hideAll.memorizationKeyForWord(endMarker)},
      );
      expect(revealedAll.isWordMasked(w1), isFalse);
      expect(revealedAll.isWordMasked(w2), isFalse);
    });

    test('LocalNotificationScheduler exposes rich unique rotating pools for Quran, Fasting & Palestine Duas', () {
      expect(LocalNotificationScheduler.dailyQuranVirtueHadiths.length, greaterThanOrEqualTo(15));
      expect(
        LocalNotificationScheduler.dailyQuranVirtueHadiths.toSet().length,
        LocalNotificationScheduler.dailyQuranVirtueHadiths.length,
      );
      expect(LocalNotificationScheduler.palestineDuas.length, greaterThanOrEqualTo(15));
      expect(
        LocalNotificationScheduler.palestineDuas.toSet().length,
        LocalNotificationScheduler.palestineDuas.length,
      );
      expect(LocalNotificationScheduler.mondayThursdayFastingHadiths.length, greaterThanOrEqualTo(10));
      expect(LocalNotificationScheduler.whiteDaysFastingHadiths.length, greaterThanOrEqualTo(8));
    });

    test('Hadith, Azkar SQLite tables & notifications contain zero modern Al-Albani/Salafi grading tags', () async {
      final res = await Process.run('python', [
        '-c',
        "import sqlite3, json, re; c=sqlite3.connect('assets/database/quran/mushaf_qiraat.db'); "
            "az=' '.join(' '.join(str(x or '') for x in r) for r in c.execute('SELECT title, content, description, reference, list_json FROM azkar')); "
            "hd=' '.join(' '.join(str(x or '') for x in r) for r in c.execute('SELECT book_name, chapter_name, sanad, text FROM hadiths')); "
            "banned=re.compile(r'ألباني|الباني|الألباني|الالباني|ابن باز|بن باز|عثيمين|العثيمين|الفوزان'); "
            "print(json.dumps({'az_bad': bool(banned.search(az)), 'hd_bad': bool(banned.search(hd))}))",
      ]);
      expect(res.exitCode, 0, reason: '${res.stderr}');
      final check = json.decode(res.stdout.toString().trim()) as Map<String, dynamic>;
      final banned = RegExp(r'ألباني|الباني|الألباني|الالباني|ابن باز|بن باز|عثيمين|العثيمين|الفوزان');
      expect(check['az_bad'], isFalse);
      expect(check['hd_bad'], isFalse);
      for (final pool in [
        LocalNotificationScheduler.dailyQuranVirtueHadiths,
        LocalNotificationScheduler.mondayThursdayFastingHadiths,
        LocalNotificationScheduler.whiteDaysFastingHadiths,
        LocalNotificationScheduler.palestineDuas,
      ]) {
        expect(pool.any((s) => banned.hasMatch(s)), isFalse);
      }
    });

    test('page_first_ayahs table maps all 604 pages to authentic Madinah Juz & Surahs', () async {
      final res = await Process.run('python', [
        '-c',
        "import sqlite3, json; c=sqlite3.connect('assets/database/quran/mushaf_qiraat.db'); "
            "total=c.execute('SELECT COUNT(*) FROM page_first_ayahs').fetchone()[0]; "
            "j5p4=c.execute('SELECT juz, page, surah_number FROM page_first_ayahs WHERE juz=5 AND page=4').fetchone(); "
            "j1p5=c.execute('SELECT juz, page, surah_number, ayah_number FROM page_first_ayahs WHERE juz=1 AND page=5').fetchone(); "
            "print(json.dumps({'total': total, 'j5p4': j5p4, 'j1p5': j1p5}))",
      ]);
      expect(res.exitCode, 0, reason: '${res.stderr}');
      final data = json.decode(res.stdout.toString().trim()) as Map<String, dynamic>;
      expect(data['total'], 604);
      expect(data['j5p4'], [5, 4, 4]);
      expect(data['j1p5'], [1, 5, 2, 25]);
    });

    test('Mp3QuranTimingService provides unified full-surah URLs & exact ayah lookup for Hafs and Shubah', () {
      expect(Mp3QuranTimingService.timingReadId(QuranReader.shubahAlHudhaifi), 305);
      expect(Mp3QuranTimingService.timingReadId(QuranReader.shubahAhmadDeeban), 276);
      expect(Mp3QuranTimingService.timingReadId(QuranReader.alafasi), 123);
      expect(
        Mp3QuranTimingService.surahMp3Url(QuranReader.alafasi, 2),
        'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/002.mp3',
      );
      const sampleSegments = [
        AyahTimingSegment(ayahNumber: 1, startMs: 0, endMs: 5000),
        AyahTimingSegment(ayahNumber: 2, startMs: 5000, endMs: 12000),
        AyahTimingSegment(ayahNumber: 3, startMs: 12000, endMs: 20000),
      ];
      expect(Mp3QuranTimingService.findStartMsForAyah(sampleSegments, 3), 12000);
      expect(Mp3QuranTimingService.findAyahAtPositionMs(sampleSegments, 15500), 3);
    });

    test('Localization ARB files (ar, en, tr) have 100% matching keys, non-empty values & matching placeholders', () {
      Map<String, dynamic> loadArb(String loc) =>
          json.decode(File('lib/config/local/intl_$loc.arb').readAsStringSync()) as Map<String, dynamic>;

      final ar = loadArb('ar');
      final en = loadArb('en');
      final tr = loadArb('tr');

      expect(ar.length, greaterThanOrEqualTo(700));
      expect(en.keys.toSet(), equals(ar.keys.toSet()));
      expect(tr.keys.toSet(), equals(ar.keys.toSet()));

      final placeholderRe = RegExp(r'\{([a-zA-Z_][a-zA-Z0-9_]*)\}');
      for (final key in ar.keys) {
        final arVal = (ar[key] as String).trim();
        final enVal = (en[key] as String).trim();
        final trVal = (tr[key] as String).trim();
        expect(arVal.isNotEmpty, isTrue, reason: 'Empty ar value for $key');
        expect(enVal.isNotEmpty, isTrue, reason: 'Empty en value for $key');
        expect(trVal.isNotEmpty, isTrue, reason: 'Empty tr value for $key');

        final arPh = placeholderRe.allMatches(arVal).map((m) => m.group(1)).toSet();
        final enPh = placeholderRe.allMatches(enVal).map((m) => m.group(1)).toSet();
        final trPh = placeholderRe.allMatches(trVal).map((m) => m.group(1)).toSet();
        expect(enPh, equals(arPh), reason: 'Placeholder mismatch in en for $key');
        expect(trPh, equals(arPh), reason: 'Placeholder mismatch in tr for $key');
      }
    });

    test('All redundant legacy JSON assets have been deleted in favor of unified SQLite', () {
      expect(File('assets/database/quran/readers_url.json').existsSync(), isFalse);
      expect(File('assets/database/tafseer/tafseers_manager_all.json').existsSync(), isFalse);
      expect(File('assets/database/quran/allQuran.json').existsSync(), isFalse);
      expect(File('assets/database/hadith/allHadith.json').existsSync(), isFalse);
      expect(File('assets/database/quran/first_ayahs_from_each_page.json').existsSync(), isFalse);
      expect(File('assets/database/azkar/allazkar.json').existsSync(), isFalse);
      expect(File('assets/database/azkar/allahNames.json').existsSync(), isFalse);
      expect(File('assets/database/tafseer/tafseers_manager.json').existsSync(), isFalse);
      expect(File('assets/database/quran/kufi_to_madani_ayah_map.json').existsSync(), isFalse);
      expect(File('assets/database/quran/yasser_salama_hadr_timings.json').existsSync(), isFalse);
    });

    test('Yasser Salama (Hadr) timings blob inside SQLite covers all 114 surahs cleanly', () async {
      expect(Mp3QuranTimingService.hasExactAyahTiming(QuranReader.yaserAlsalamahHadr), isTrue);
      expect(
        Mp3QuranTimingService.surahMp3Url(QuranReader.yaserAlsalamahHadr, 1),
        'https://media.way2quran.com/yasser-salama/hafs-an-asim/hadr/001.mp3',
      );
      final res = await Process.run('python', [
        '-c',
        "import sqlite3, json; c=sqlite3.connect('assets/database/quran/mushaf_qiraat.db'); "
            "raw=c.execute(\"SELECT json_value FROM app_json_blobs WHERE key='yasser_salama_hadr_timings'\").fetchone()[0]; "
            "s=json.loads(raw)['surahs']; "
            "print(json.dumps({'count': len(s), 's1': len(s['1']), 's99': len(s['99'])}))",
      ]);
      expect(res.exitCode, 0, reason: '${res.stderr}');
      final data = json.decode(res.stdout.toString().trim()) as Map<String, dynamic>;
      expect(data['count'], 114);
      expect(data['s1'], 7);
      expect(data['s99'] as int, greaterThanOrEqualTo(8));
    });

    test('IAudioPlayer speed presets stay strictly within 1.0x to 1.5x', () {
      expect(IAudioPlayer.minSpeed, 1.0);
      expect(IAudioPlayer.maxSpeed, 1.5);
      expect(IAudioPlayer.speedPresets.first, 1.0);
      expect(IAudioPlayer.speedPresets.last, 1.5);
      expect(
        IAudioPlayer.speedPresets.every((s) => s >= 1.0 && s <= 1.5),
        isTrue,
      );
    });

    test('PrayerAutoMuteSettings defaults, serialization & midnight wrap-around work accurately', () {
      final defaults = PrayerAutoMuteSettings.defaults();
      expect(defaults.enabled, isTrue);
      expect(defaults.defaultDelayMinutes, 0);
      expect(defaults.defaultDurationMinutes, 20);
      expect(defaults.customizePerPrayer, isFalse);

      // Right after Adhan (0m delay) for 20m duration
      final (dStart, dEnd) =
          defaults.computeMuteRange(Time(hour: 12, minute: 15), PrayTimeType.duhr);
      expect((dStart.hour, dStart.minute), (12, 15));
      expect((dEnd.hour, dEnd.minute), (12, 35));

      // Midnight wrap-around: Isha 23:50 + 15m Iqamah delay => 00:05 .. 00:35 (30m mute)
      final custom = defaults
          .copyWith(
            enabled: true,
            defaultDelayMinutes: 15,
            defaultDurationMinutes: 30,
            customizePerPrayer: true,
          )
          .withPrayerOverride(
            PrayTimeType.isha,
            const PrayerMuteWindowConfig(
              enabled: true,
              delayAfterAdhanMinutes: 15,
              muteDurationMinutes: 30,
            ),
          );
      final (iStart, iEnd) =
          custom.computeMuteRange(Time(hour: 23, minute: 50), PrayTimeType.isha);
      expect((iStart.hour, iStart.minute), (0, 5));
      expect((iEnd.hour, iEnd.minute), (0, 35));

      // Round-trip persistence
      final restored = PrayerAutoMuteSettings.fromMap(custom.toMap());
      expect(restored, equals(custom));
    });

    test('OfflinePrayerCalendarBuilder builds 30-day accurate schedule with Sunrise & offsets', () {
      final start = DateTime(2026, 12, 24);
      final calendar = OfflinePrayerCalendarBuilder.buildRolling30DayCalendar(
        latitude: 41.0082,
        longitude: 28.9784,
        startDate: start,
        method: CalculationMethod.turkey,
        madhab: Madhab.shafi,
        minuteOffsets: const {
          PrayTimeType.fajr: 2,
          PrayTimeType.duhr: 0,
          PrayTimeType.asr: -1,
          PrayTimeType.maghrib: 0,
          PrayTimeType.isha: 0,
        },
      );
      expect(calendar.length, 30);
      expect(calendar.containsKey('2026-12-24'), isTrue);
      expect(calendar.containsKey('2027-01-22'), isTrue);
      for (final day in calendar.values) {
        expect(day.fajrTime.contains(':'), isTrue);
        expect(day.sunTime.contains(':'), isTrue);
        expect(day.duhrTime.contains(':'), isTrue);
        expect(day.asrTime.contains(':'), isTrue);
        expect(day.maghribTime.contains(':'), isTrue);
        expect(day.ishaTime.contains(':'), isTrue);
      }

      // Monthly AlAdhan calendar endpoint URL matches standard format
      final url = AdhanApi.monthlyCalendar(
        latitude: 41.0082,
        longitude: 28.9784,
        year: 2026,
        month: 12,
        method: CalculationMethod.turkey,
        madhab: Madhab.hanafi,
      );
      expect(url, contains('/v1/calendar/2026/12'));
      expect(url, contains('method=13'));
      expect(url, contains('school=1'));
    });

    test('quran_ayahs SQLite table maintains 604-page & 6236-ayah monotonic integrity', () async {
      final res = await Process.run('python', [
        '-c',
        "import sqlite3, json\n"
            "c=sqlite3.connect('assets/database/quran/mushaf_qiraat.db')\n"
            "rows=c.execute('SELECT surah_number, ayah_number, page FROM quran_ayahs ORDER BY id ASC').fetchall()\n"
            "surahs=len({r[0] for r in rows})\n"
            "prev_p=0; total=0; pages=set(); prev_s=-1; prev_a=-1; bad=''\n"
            "for s,a,p in rows:\n"
            "  if s!=prev_s: prev_s=s; prev_a=-1\n"
            "  if a<=prev_a: bad=f'non-mono {s}:{a}'; break\n"
            "  prev_a=a\n"
            "  if a==0: continue\n"
            "  total+=1\n"
            "  if p<prev_p: bad=f'back-page {s}:{a}'; break\n"
            "  prev_p=p; pages.add(p)\n"
            "s88=c.execute('SELECT MAX(page) FROM quran_ayahs WHERE surah_number=88').fetchone()[0]\n"
            "s89_23=c.execute('SELECT page FROM quran_ayahs WHERE surah_number=89 AND ayah_number=23').fetchone()[0]\n"
            "s90=c.execute('SELECT MAX(page) FROM quran_ayahs WHERE surah_number=90').fetchone()[0]\n"
            "print(json.dumps({'surahs': surahs, 'total': total, 'pages': len(pages), 'bad': bad, 's88': s88, 's89_23': s89_23, 's90': s90}))",
      ]);
      expect(res.exitCode, 0, reason: '${res.stderr}');
      final data = json.decode(res.stdout.toString().trim()) as Map<String, dynamic>;
      expect(data['bad'], '');
      expect(data['surahs'], 114);
      expect(data['total'], 6236);
      expect(data['pages'], 604);
      expect(data['s88'], 592);
      expect(data['s89_23'], 593);
      expect(data['s90'], 594);
    });
  });
}
