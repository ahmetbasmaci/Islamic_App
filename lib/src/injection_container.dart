import 'package:get_it/get_it.dart';
import 'package:zad_almumin/core/database/database_manager.dart';
import 'package:zad_almumin/core/database/i_database_manager.dart';
import 'package:zad_almumin/core/packages/app_internet_connection/app_internet_connection.dart';
import 'package:zad_almumin/core/services/app_review_service.dart';
import 'package:zad_almumin/core/services/files_service.dart';
import 'package:zad_almumin/core/services/json_service.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/features/app_developer/app_developer.dart';
import 'package:zad_almumin/features/favorite/presentation/cubit/favorite_cubit.dart';
import 'package:zad_almumin/features/khatmah/data/datasources/khatmah_local_data_source.dart';
import 'package:zad_almumin/features/khatmah/presentation/cubit/khatmah_cubit.dart';
import 'package:zad_almumin/features/qiraat_guide/qiraat_guide.dart';
import 'package:zad_almumin/features/quran_questions/quran_questions.dart';
import 'package:zad_almumin/features/tafseer/tafseer.dart';
import '../core/packages/audio_manager/audio_player.dart';
import '../core/packages/local_storage/local_storage.dart';
import '../core/packages/location_detector/location_detector.dart';
import '../core/utils/api/ayah/ayah_api.dart';
import '../core/utils/api/consumer/consumer.dart';
import '../core/utils/firebase/firebase.dart';
import '../features/alarm/alarm.dart';
import '../features/azkar/azkar.dart';
import '../features/favorite/data/datasources/favorite_get_all_data_source.dart';
import '../features/favorite/data/repositories/favorite_repository.dart';
import '../features/favorite/domain/repositories/i_favorite_repository.dart';
import '../features/favorite/domain/usecases/favorite_get_all_use_case.dart';
import '../features/favorite_button/favorite_button.dart';
import '../features/home/home.dart';
import '../features/locale/locale.dart';
import '../features/pray_times/pray_times.dart';
import '../features/quran/quran.dart';
import '../features/theme/theme.dart';

class GetItManager {
  GetItManager._();
  static final _instance = GetItManager._();
  static GetItManager get instance => _instance;

  ThemeCubit get themeCubit => _sl<ThemeCubit>();
  LocaleCubit get localeCubit => _sl<LocaleCubit>();

  HomeCubit get homeCubit => _sl<HomeCubit>();
  HomeHadithCardCubit get homeHadithCardCubit => _sl<HomeHadithCardCubit>();
  HomeQuranCardCubit get homeQuranCardCubit => _sl<HomeQuranCardCubit>();
  HomeQuranAudioButtonCubit get homeQuranAudioButtonCubit => _sl<HomeQuranAudioButtonCubit>();
  HomeQuranAudioProgressCubit get homeQuranAudioProgressCubit => _sl<HomeQuranAudioProgressCubit>();

  AzkarCubit get azkarCubit => _sl<AzkarCubit>();
  AlarmCubit get alarmCubit => _sl<AlarmCubit>();

  PrayTimesCubit get prayTimesCubit => _sl<PrayTimesCubit>();

  QuranCubit get quranCubit => _sl<QuranCubit>();
  MushafQiraatCubit get mushafQiraatCubit => _sl<MushafQiraatCubit>();
  QiraatGuideCubit get qiraatGuideCubit => _sl<QiraatGuideCubit>();
  QuranSearchCubit get quranSearchCubit => _sl<QuranSearchCubit>();
  QuranReaderCubit get quranReaderCubit => _sl<QuranReaderCubit>();
  QuranEndDrawerCubit get quranEndDrawerCubit => _sl<QuranEndDrawerCubit>();
  QuranAudioButtonCubit get quranAudioButtonCubit => _sl<QuranAudioButtonCubit>();

  TafseerCubit get tafseerCubit => _sl<TafseerCubit>();
  QuranReaderSurhDownloadCubit get quranReaderSurahDownloadCubit => _sl<QuranReaderSurhDownloadCubit>();
  QuranReaderSurhDownloadItemCubit get quranReaderSurhDownloadItemCubit => _sl<QuranReaderSurhDownloadItemCubit>();

  TafseerDownloadCubit get tafseerDownloadCubit => _sl<TafseerDownloadCubit>();

  QuranQuestionsCubit get quranQuestionsCubit => _sl<QuranQuestionsCubit>();

  AppDeveloperCubit get appDeveloperCubit => _sl<AppDeveloperCubit>();
  FavoriteCubit get favoriteCubit => _sl<FavoriteCubit>();
  FavoriteButtonCubit get favoriteButtonCubit => _sl<FavoriteButtonCubit>();
  KhatmahCubit get khatmahCubit => _sl<KhatmahCubit>();
  AppReviewService get appReviewService => _sl<AppReviewService>();
  ILocationDetector get locationDetector => _sl<ILocationDetector>();
  ILocalStorage get localStorage => _sl<ILocalStorage>();
  IAudioPlayer get audioPlayer => _sl<IAudioPlayer>();
  IFilesService get filesService => _sl<IFilesService>();
  DownloadReaderSurahUseCase get downloadReaderSurahUseCase => _sl<DownloadReaderSurahUseCase>();

  final _sl = GetIt.instance;

  void initSync() {
    _initExternalSync();
    _initTheme();
    _initLcoale();
    _initQuranSync();
    _initAzkar();
    _initAlarm();
    _initPrayTimes();
    _initHome();
    _initTafseer();
    _initQuranReaderSurahDownload();
    _initQuranQuestionsSync();
    _initAppDeveloper();
    _initFavorite();
    _initFavoriteButton();
    _initKhatmahAndReview();
  }

  /// Warms up heavy JSON/DB/notification data in background isolates after first frame.
  Future<void> warmUpBackgroundData() async {
    await Future.wait([
      ensureQuranDataLoaded(),
      _sl<INotificationScheduler>().init(),
      ensureQuranQuestionsLoaded(),
    ]);
  }

  Future<void> ensureQuranDataLoaded() => _sl<IQuranDataDataSource>().ensureLoaded();

  Future<void> ensureQuranQuestionsLoaded() =>
      _sl<IQuranQuestionGetRandomPageStartAyahDataSource>().ensureLoaded();

  Future<void> init() async {
    initSync();
    await warmUpBackgroundData();
  }

  void _initExternalSync() {
    //!External
    _sl.registerLazySingleton<IAudioPlayer>(() => AudioPlayer());
    _sl.registerLazySingleton<IAyahApi>(() => AyahApi());
    _sl.registerLazySingleton<ILocalStorage>(() => LocalStorage());
    _sl.registerLazySingleton<ApiConsumer>(() => HttpConsumer());
    _sl.registerLazySingleton<IAppInternetConnection>(() => AppInternetConnection());
    _sl.registerLazySingleton<ILocationDetector>(() => LocationDetector());
    _sl.registerLazySingleton<IJsonService>(() => JsonService());
    _sl.registerLazySingleton<IFilesService>(() => FilesService());
    _sl.registerLazySingleton<INotificationScheduler>(() => LocalNotificationScheduler());
    _sl.registerLazySingleton<IDatabaseManager>(
      () => DatabaseManager(),
      dispose: (databaseManager) async {
        await databaseManager.closeDatabase();
      },
    );
    _sl.registerLazySingleton<IFirebaseStorageConsumer>(() => FirebaseStorageConsumer());
  }

  Future _initTheme() async {
    //!Cubit
    _sl.registerFactory(() => ThemeCubit(localStorage: _sl()));
  }

  Future _initLcoale() async {
    //!Cubit
    _sl.registerFactory(() => LocaleCubit(localStorage: _sl()));
  }

  Future _initHome() async {
//!DataSource
    _sl.registerLazySingleton<IHomeCardPlayPauseSingleAudioDataSource>(
      () => HomeCardPlayPauseSingleAudioDataSource(
        audioService: _sl(),
        apiConsumer: _sl(),
        fileService: _sl(),
        ayahApi: _sl(),
        appInternetConnection: _sl(),
      ),
    );
    _sl.registerLazySingleton<IHomeCardGetRandomHadithDataSource>(
      () => HomeCardGetRandomHadithDataSource(
        jsonService: _sl(),
      ),
    );
    _sl.registerLazySingleton<IHomeCardAudioPorgressDataSource>(
      () => HomeCardAudioPorgressDataSource(
        audioService: _sl(),
      ),
    );

    //!Repository
    _sl.registerLazySingleton<IHomeRepository>(
      () => HomeRepository(
        homeCardPlayPauseSingleAudioDataSource: _sl(),
        homeCardGetRandomHadithDataSource: _sl(),
        homeCardAudioPorgressDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => HomeCardPlayPauseSingleAudioUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => HomeCardGetRandomHadithUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => HomeCardGetRandomAyahUseCase(quranDataRepository: _sl()));
    _sl.registerLazySingleton(() => HomeCardGetNextAyahUseCase(quranDataRepository: _sl()));
    _sl.registerLazySingleton(() => HomeCardAudioPorgressUseCase(homeRepository: _sl()));
    _sl.registerLazySingleton(() => CheckIfAyahDownloadedBeforeUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => DownloadReaderAyahUseCase(repository: _sl()));

    //!Cubit
    _sl.registerFactory(() => HomeCubit());
    _sl.registerFactory(() => HomeHadithCardCubit(
          homeCardGetRandomHadithUseCase: _sl(),
        ));
    _sl.registerFactory(() => HomeQuranCardCubit(
          homeCardGetRandomAyahUseCase: _sl(),
          homeCardGetNextAyahUseCase: _sl(),
        ));
    _sl.registerFactory(() => HomeQuranAudioButtonCubit(
          playPauseSingleAudioUseCase: _sl(),
          checkIfAyahDownloadedBeforeUsecase: _sl(),
          downloadReaderAyahUseCase: _sl(),
        ));
    _sl.registerFactory(() => HomeQuranAudioProgressCubit(homeCardAudioPorgressUseCase: _sl()));
  }

  Future _initAzkar() async {
//!DataSource
    _sl.registerLazySingleton<IZikrCardGetZikrDataSource>(() => ZikrCardGetZikrDataSource(
          jsonService: _sl(),
        ));
    _sl.registerLazySingleton<IZikrCardGetAllahNamesDataSource>(() => ZikrCardGetAllahNamesDataSource(
          jsonService: _sl(),
        ));

    //!Repository
    _sl.registerLazySingleton<IAzkarRepository>(
      () => AzkarRepository(
        zikrCardGetZikrDataSource: _sl(),
        zikrCardGetAllahNamesDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => ZikrCardGetZikrUseCase(azkarRepository: _sl()));
    _sl.registerLazySingleton(() => ZikrCardGetAllahNamesUseCase(azkarRepository: _sl()));

    //!Cubit

    _sl.registerFactory(() => AzkarCubit(
          zikrCardGetZikrUseCase: _sl(),
          zikrCardGetAllahNamesUseCase: _sl(),
        ));
  }

  Future _initAlarm() async {
//!DataSource
    _sl.registerLazySingleton<IAlarmGetDatapartDataSource>(() => AlarmGetDatapartDataSource(
          localStorage: _sl(),
        ));

    //!Repository
    _sl.registerLazySingleton<IAlarmRepository>(
      () => AlarmRepository(alarmGetDatapartDataSource: _sl()),
    );

    //!usecase
    _sl.registerLazySingleton(() => GetAlarmPartDataUseCase(alarmrepository: _sl()));
    _sl.registerLazySingleton(() => UpdateAlarmModelUseCase(alarmrepository: _sl()));

    //!Cubit

    _sl.registerFactory(() => AlarmCubit(
          getAlarmPartDataUseCase: _sl(),
          triggerAlarmActivatingUseCase: _sl(),
          notificationScheduler: _sl(),
        ));
  }

  Future _initPrayTimes() async {
//!DataSource
    _sl.registerLazySingleton<IGetPrayTimeDataSource>(() => GetPrayTimeDataSource(
          apiConsumer: _sl(),
          appInternetConnection: _sl(),
        ));

    //!Repository
    _sl.registerLazySingleton<IPrayTimesRepository>(
      () => PrayTimesRepository(getPrayTimeDataSource: _sl()),
    );

    //!usecase
    _sl.registerLazySingleton(() => GetPrayTimeUseCase(
          prayTimesRepository: _sl(),
        ));

    //!Cubit
    _sl.registerFactory(() => PrayTimesCubit(
          getPrayTimeseCase: _sl(),
          locationDetector: _sl(),
          localStorage: _sl(),
          notificationScheduler: _sl(),
          apiConsumer: _sl(),
        ));
  }

  void _initQuranSync() {
    //!DataSource
    _sl.registerLazySingleton<IQuranDataDataSource>(
      () => QuranDataDataSource(
        localStorage: _sl(),
        jsonService: _sl(),
        fileService: _sl(),
      ),
    );
    _sl.registerLazySingleton<IMushafQiraatDataSource>(
      () => MushafQiraatDataSource(localStorage: _sl()),
    );
    _sl.registerLazySingleton<IQiraatRulesDataSource>(
      () => QiraatRulesLocalDataSource(),
    );
    _sl.registerLazySingleton<IQuranAudioProgressDataSource>(() => QuranAudioProgressDataSource(audioService: _sl()));
    _sl.registerLazySingleton<IQuranAudioDataSource>(
      () => QuranAudioDataSource(
        apiConsumer: _sl(),
        appInternetConnection: _sl(),
        audioService: _sl(),
        fileService: _sl(),
        ayahApi: _sl(),
      ),
    );
    _sl.registerLazySingleton<IQuranDownloadDataSource>(() => QuranDownloadDataSource(
          apiConsumer: _sl(),
          filesService: _sl(),
          ayahApi: _sl(),
          appInternetConnection: _sl(),
        ));

    //!Repository
    _sl.registerLazySingleton<IQuranDataRepository>(
      () => QuranDataRepository(
        quranDataDataSource: _sl(),
        quranAudioDataSource: _sl(),
        quranAudioProgressDataSource: _sl(),
        quranDownloadDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => QuranPlayPauseAudioUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranStopAudioUseCase(repository: _sl()));

    //!Cubit
    _sl.registerFactory(
      () => QuranCubit(
        quranDataRepository: _sl(),
        tafseerManagerRepository: _sl(),
      ),
    );
    _sl.registerFactory(
      () => MushafQiraatCubit(
        dataSource: _sl(),
      ),
    );
    _sl.registerFactory(
      () => QiraatGuideCubit(
        rulesDataSource: _sl(),
        mushafDataSource: _sl(),
      ),
    );
    _sl.registerFactory(
      () => QuranSearchCubit(
        quranDataRepository: _sl(),
      ),
    );
    _sl.registerFactory(
      () => QuranReaderCubit(
        quranDataRepository: _sl(),
      ),
    );
    _sl.registerFactory(
      () => QuranEndDrawerCubit(
        quranDataRepository: _sl(),
      ),
    );
    _sl.registerFactory(
      () => QuranAudioButtonCubit(
        playPauseAudioUseCase: _sl(),
        stopAudioUseCase: _sl(),
        checkIfSurahDownloadedBeforeUsecase: _sl(),
        downloadReaderSurahUseCase: _sl(),
      ),
    );
  }

  Future _initTafseer() async {
//!DataSource
    _sl.registerLazySingleton<ITafseerManagertaSource>(() => TafseerManagerDataSource(
          jsonService: _sl(),
          filesService: _sl(),
        ));
    _sl.registerLazySingleton<ITafseerDownloaderDataSource>(() => TafseerDownloaderDataSource(
          firebaseStorageConsumer: _sl(),
          apiConsumer: _sl(),
          filesService: _sl(),
        ));
    _sl.registerLazySingleton<ITafseerFileDataSource>(() => TafseerFileDataSource(
          filesService: _sl(),
        ));
    _sl.registerLazySingleton<ITafseerSelectedDataSource>(() => TafseerSelectedDataSource(
          localStorage: _sl(),
          filesService: _sl(),
        ));

    //!Repository
    _sl.registerLazySingleton<ITafseerRepository>(
      () => TafseerRepository(
        tafseerManagerDataSource: _sl(),
        tafseerDownloaderDataSource: _sl(),
        tafseerFileDataSource: _sl(),
        tafseerSelectedDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => TafseerGetAllManagerUseCase(tafseerRepository: _sl()));
    _sl.registerLazySingleton(() => TafseerCheckIfDownloadedUseCase(tafseerRepository: _sl()));
    _sl.registerLazySingleton(() => TafseerDownloadUseCase(tafseerRepository: _sl()));
    _sl.registerLazySingleton(() => TafseerDownloadStreamUseCase(tafseerRepository: _sl()));
    _sl.registerLazySingleton(() => TafseerWriteDataIntoFileAsBytesSyncUseCase(tafseerRepository: _sl()));
    _sl.registerLazySingleton(() => TafseerSaveSelectedIdUseCase(tafseerRepository: _sl()));
    _sl.registerLazySingleton(() => TafseerGetSelectedTafseerId(tafseerRepository: _sl()));
    _sl.registerLazySingleton(() => TafseerGetTafseerDataUseCase(tafseerRepository: _sl()));

    //!Cubit
    _sl.registerFactory(
      () => TafseerCubit(
        getAllTafseersUseCase: _sl(),
        tafseerSaveSelectedIdUseCase: _sl(),
        tafseerGetSelectedTafseerId: _sl(),
        tafseerGetTafseerDataUseCase: _sl(),
      ),
    );
    _sl.registerFactory(
      () => TafseerDownloadCubit(
        checkTafseerIfDownloadedUseCase: _sl(),
        tafseerDownloadUseCase: _sl(),
        tafseerDownloadStreamUseCase: _sl(),
        tafseerWriteDataIntoFileAsBytesSyncUseCase: _sl(),
      ),
    );
  }

  Future _initQuranReaderSurahDownload() async {
    //!DataSource

    //!Repository

    //!usecase
    _sl.registerLazySingleton(() => DownloadReaderSurahUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => CheckIfSurahDownloadedBeforeUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => GetAllSurahsUseCase(repository: _sl()));

    //!Cubit
    _sl.registerFactory(
      () => QuranReaderSurhDownloadCubit(
        getAllSurahsUsecase: _sl(),
      ),
    );

    _sl.registerFactory(
      () => QuranReaderSurhDownloadItemCubit(
        checkIfSurahDownloadedBeforeUsecase: _sl(),
        downloadReaderSurahUseCase: _sl(),
      ),
    );
  }

  void _initQuranQuestionsSync() {
    //!DataSource
    _sl.registerLazySingleton<IQuranQuestionGetRandomPageStartAyahDataSource>(
      () => QuranQuestionGetRandomPageStartAyahDataSource(jsonService: _sl()),
    );

    _sl.registerLazySingleton<IQuranQuestionSaveToDbDataSource>(
      () => QuranQuestionSaveToDbDataSource(
        localStorage: _sl(),
      ),
    );
    _sl.registerLazySingleton<IQuranQuestionReadFromDbDataSource>(
      () => QuranQuestionReadFromDbDataSource(
        localStorage: _sl(),
      ),
    );

    //!Repository
    _sl.registerLazySingleton<IQuranQuestionRepository>(
      () => QuranQuestionRepository(
        quranQuestionGetRandomPageStartAyahDataSource: _sl(),
        quranQuestionSaveToDbDataSource: _sl(),
        quranQuestionReadFromDbDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => QuranQuestionSaveJuzFromUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionSaveJuzToUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionSavePageToUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionSaveQuestionTypeUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionGetAnswerTypeUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionGetJuzFromUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionGetJuzToUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionGetPageToUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionGetQuestionTypeUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionGetPageFromUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionSavePageFromUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionGetRandomAyahUseCase(repository: _sl()));
    _sl.registerLazySingleton(() => QuranQuestionSaveAnswerTypeUseCase(repository: _sl()));

    //!Cubit
    _sl.registerFactory(
      () => QuranQuestionsCubit(
        quranQuestionSaveJuzFromUseCase: _sl(),
        quranQuestionSaveJuzToUseCase: _sl(),
        quranQuestionSavePageToUseCase: _sl(),
        quranQuestionSaveQuestionTypeUseCase: _sl(),
        quranQuestionGetAnswerTypeUseCase: _sl(),
        quranQuestionGetJuzFromUseCase: _sl(),
        quranQuestionGetJuzToUseCase: _sl(),
        quranQuestionGetPageToUseCase: _sl(),
        quranQuestionGetQuestionTypeUseCase: _sl(),
        quranQuestionGetPageFromUseCase: _sl(),
        quranQuestionSavePageFromUseCase: _sl(),
        quranQuestionGetRandomAyahUseCase: _sl(),
        quranQuestionSaveAnswerTypeUseCase: _sl(),
      ),
    );
  }

  Future _initAppDeveloper() async {
    //!DataSource
    _sl.registerLazySingleton<IAppDeveloperSaveMessageToDbDataSource>(
      () => AppDeveloperSaveMessageToDbDataSource(
        firebaseStorageConsumer: _sl(),
      ),
    );

    //!Repository
    _sl.registerLazySingleton<IAppDeveloperRepository>(
      () => AppDeveloperRepository(
        appDeveloperSaveMessageToDbDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => AppDeveloperSaveMessageToDbUseCase(
          appDeveloperRepository: _sl(),
        ));

    //!Cubit
    _sl.registerFactory(
      () => AppDeveloperCubit(
        appDeveloperSaveMessageToDbUseCase: _sl(),
      ),
    );
  }

  Future _initFavorite() async {
    //!DataSource
    _sl.registerLazySingleton<IFavoriteGetAllDataSource>(() => FavoriteGetAllDataSource(
          databaseManager: _sl(),
        ));

    //!Repository
    _sl.registerLazySingleton<IFavoriteRepository>(
      () => FavoriteRepository(
        getAllDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => FavoriteGetAllUseCase(favoriteRepository: _sl()));

    //!Cubit
    _sl.registerFactory(() => FavoriteCubit(favoriteGetAllUseCase: _sl()));
  }

  Future _initFavoriteButton() async {
    //!DataSource
    _sl.registerLazySingleton<IFavoriteButtonReadWriteDataSource>(
        () => FavoriteButtonReadWriteDataSource(databaseManager: _sl()));
    _sl.registerLazySingleton<IFavoriteButtonCheckContentIfFavoriteDataSource>(
        () => FavoriteButtonCheckContentIfFavoriteDataSource(databaseManager: _sl()));

    //!Repository
    _sl.registerLazySingleton<IFavoriteButtonRepository>(
      () => FavoriteButtonRepository(
        checkContentIfFavoriteDataSource: _sl(),
        readWriteDataSource: _sl(),
      ),
    );

    //!usecase
    _sl.registerLazySingleton(() => FavoriteButtonAddItemUseCase(favoriteRepository: _sl()));
    _sl.registerLazySingleton(() => FavoriteButtonCheckContentIfFavoriteUseCase(favoriteRepository: _sl()));
    _sl.registerLazySingleton(() => FavoriteButtonRemoveItemUseCase(favoriteRepository: _sl()));

    //!Cubit
    _sl.registerFactory(
      () => FavoriteButtonCubit(
        favoriteButtonAddItemUseCase: _sl(),
        favoriteButtonCheckContentIfFavoriteUseCase: _sl(),
        favoriteButtonRemoveItemUseCase: _sl(),
      ),
    );
  }

  void _initKhatmahAndReview() {
    _sl.registerLazySingleton<AppReviewService>(
      () => AppReviewService(localStorage: _sl()),
    );
    _sl.registerLazySingleton<IKhatmahLocalDataSource>(
      () => KhatmahLocalDataSource(localStorage: _sl()),
    );
    _sl.registerLazySingleton<KhatmahCubit>(
      () => KhatmahCubit(
        dataSource: _sl(),
        reviewService: _sl(),
      ),
    );
  }
}
