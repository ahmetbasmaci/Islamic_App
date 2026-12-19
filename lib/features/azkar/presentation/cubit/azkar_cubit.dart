import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/utils/params/params.dart';
import '../../../../config/local/l10n.dart';
import '../../../../core/utils/resources/app_constants.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/utils/resources/resources.dart';
import '../../azkar.dart';

part 'azkar_state.dart';

class AzkarCubit extends Cubit<AzkarState> {
  AzkarCubit({
    required this.zikrCardGetZikrUseCase,
    required this.zikrCardGetAllahNamesUseCase,
  }) : super(AzkarpageInitialState());
  final ZikrCardGetZikrUseCase zikrCardGetZikrUseCase;
  final ZikrCardGetAllahNamesUseCase zikrCardGetAllahNamesUseCase;

  AppStrings get _strings {
    final ctx = AppConstants.navigatorKey.currentContext;
    if (ctx != null) {
      final fromCtx = AppStrings.maybeOf(ctx);
      if (fromCtx != null) return fromCtx;
    }
    return AppStrings.current;
  }

  ZikrCategoryModel _buildCategory(
    ZikrCategories category, {
    required String imagePath,
    required IconData icon,
    AppStrings? strings,
  }) {
    final s = strings ?? _strings;
    return ZikrCategoryModel(
      title: category.localizedTitle(s),
      category: category,
      imagePath: imagePath,
      icon: icon,
    );
  }

  List<ZikrCategoryModel> getAllAzkarCategories([AppStrings? strings]) => [
        _buildCategory(
          ZikrCategories.morning,
          imagePath: AppImages.morning,
          icon: Icons.wb_sunny_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.evening,
          imagePath: AppImages.evening,
          icon: Icons.nights_stay_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.afterPrayer,
          imagePath: AppImages.mosque,
          icon: Icons.mosque_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.sleep,
          imagePath: AppImages.sleep,
          icon: Icons.bedtime_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.wakeUp,
          imagePath: AppImages.wakeUp,
          icon: Icons.wb_twilight_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.adhanWudu,
          imagePath: AppImages.mosque,
          icon: Icons.water_drop_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.mosqueEnter,
          imagePath: AppImages.mosque,
          icon: Icons.door_front_door_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.mosqueExit,
          imagePath: AppImages.mosque,
          icon: Icons.meeting_room_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.homeEnter,
          imagePath: AppImages.home,
          icon: Icons.home_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.homeExit,
          imagePath: AppImages.home,
          icon: Icons.directions_walk_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.eatingBefore,
          imagePath: AppImages.eating,
          icon: Icons.restaurant_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.eatingAfter,
          imagePath: AppImages.eating,
          icon: Icons.dining_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.toiletEnter,
          imagePath: AppImages.toilet,
          icon: Icons.login_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.toiletExit,
          imagePath: AppImages.toilet,
          icon: Icons.logout_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.distress,
          imagePath: AppImages.quran,
          icon: Icons.volunteer_activism_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.ruqyahSick,
          imagePath: AppImages.quran,
          icon: Icons.healing_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.rainWind,
          imagePath: AppImages.morning,
          icon: Icons.thunderstorm_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.travel,
          imagePath: AppImages.travel,
          icon: Icons.flight_takeoff_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.dailySunnah,
          imagePath: AppImages.quran,
          icon: Icons.auto_awesome_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.comprehensiveDua,
          imagePath: AppImages.quran,
          icon: Icons.favorite_rounded,
          strings: strings,
        ),
        _buildCategory(
          ZikrCategories.haj,
          imagePath: AppImages.kaba,
          icon: Icons.location_city_rounded,
          strings: strings,
        ),
      ];

  List<ZikrCategoryModel> getAllahNamesCategories([AppStrings? strings]) => [
        _buildCategory(
          ZikrCategories.allahNames,
          imagePath: AppImages.quran,
          icon: Icons.stars_rounded,
          strings: strings,
        ),
      ];

  List<ZikrCategoryModel> get zikrCategoryModelsAllAzkars => getAllAzkarCategories();

  List<ZikrCategoryModel> get zikrCategoryModelsAllahNames => getAllahNamesCategories();

  var scrollController = ScrollController();

  Future<void> readData(ZikrCategories zikrCategory) async {
    emit(AzkarpageLoadingState());
    if (zikrCategory == ZikrCategories.allahNames) {
      _raedAllahNames();
    } else {
      _raedAllAzkar(zikrCategory);
    }
  }

  Future<void> _raedAllahNames() async {
    var result = await zikrCardGetAllahNamesUseCase.call(NoParams());
    result.fold(
      (l) => emit(AzkarpageFieldState(l.message)),
      (allahNamesDataList) => emit(AzkarpageLoadedState(allahNamesDataList: allahNamesDataList)),
    );
  }

  Future<void> _raedAllAzkar(ZikrCategories zikrCategory) async {
    var result = await zikrCardGetZikrUseCase.call(GetZikrCardDataParams(zikrCategory: zikrCategory));
    result.fold(
      (l) => emit(AzkarpageFieldState(l.message)),
      (zikrDataList) => emit(AzkarpageLoadedState(zikrDataList: zikrDataList)),
    );
  }

  @override
  Future<void> close() {
    scrollController.dispose();
    return super.close();
  }
}
