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

  final List<ZikrCategoryModel> zikrCategoryModelsAllAzkars = [
    ZikrCategoryModel(
      title: AppStrings.of(AppConstants.context).morningZikr,
      category: ZikrCategories.morning,
      imagePath: AppImages.morning,
      icon: Icons.wb_sunny_rounded,
    ),
    ZikrCategoryModel(
      title: AppStrings.of(AppConstants.context).eveningZikr,
      category: ZikrCategories.evening,
      imagePath: AppImages.evening,
      icon: Icons.nights_stay_rounded,
    ),
    ZikrCategoryModel(
      title: 'أذكار بعد الصلاة',
      category: ZikrCategories.afterPrayer,
      imagePath: AppImages.mosque,
      icon: Icons.mosque_rounded,
    ),
    ZikrCategoryModel(
      title: AppStrings.of(AppConstants.context).sleepZikr,
      category: ZikrCategories.sleep,
      imagePath: AppImages.sleep,
      icon: Icons.bedtime_rounded,
    ),
    ZikrCategoryModel(
      title: AppStrings.of(AppConstants.context).wakeUpZikr,
      category: ZikrCategories.wakeUp,
      imagePath: AppImages.wakeUp,
      icon: Icons.wb_twilight_rounded,
    ),
    ZikrCategoryModel(
      title: 'الأذان والوضوء',
      category: ZikrCategories.adhanWudu,
      imagePath: AppImages.mosque,
      icon: Icons.water_drop_rounded,
    ),
    ZikrCategoryModel(
      title: 'دخول المسجد',
      category: ZikrCategories.mosqueEnter,
      imagePath: AppImages.mosque,
      icon: Icons.door_front_door_rounded,
    ),
    ZikrCategoryModel(
      title: 'الخروج من المسجد',
      category: ZikrCategories.mosqueExit,
      imagePath: AppImages.mosque,
      icon: Icons.meeting_room_rounded,
    ),
    ZikrCategoryModel(
      title: 'دخول المنزل',
      category: ZikrCategories.homeEnter,
      imagePath: AppImages.home,
      icon: Icons.home_rounded,
    ),
    ZikrCategoryModel(
      title: 'الخروج من المنزل',
      category: ZikrCategories.homeExit,
      imagePath: AppImages.home,
      icon: Icons.directions_walk_rounded,
    ),
    ZikrCategoryModel(
      title: 'دعاء بدء الطعام',
      category: ZikrCategories.eatingBefore,
      imagePath: AppImages.eating,
      icon: Icons.restaurant_rounded,
    ),
    ZikrCategoryModel(
      title: 'الانتهاء من الطعام',
      category: ZikrCategories.eatingAfter,
      imagePath: AppImages.eating,
      icon: Icons.dining_rounded,
    ),
    ZikrCategoryModel(
      title: 'دعاء دخول الخلاء',
      category: ZikrCategories.toiletEnter,
      imagePath: AppImages.toilet,
      icon: Icons.login_rounded,
    ),
    ZikrCategoryModel(
      title: 'الخروج من الخلاء',
      category: ZikrCategories.toiletExit,
      imagePath: AppImages.toilet,
      icon: Icons.logout_rounded,
    ),
    ZikrCategoryModel(
      title: 'أدعية الهم والكرب',
      category: ZikrCategories.distress,
      imagePath: AppImages.quran,
      icon: Icons.volunteer_activism_rounded,
    ),
    ZikrCategoryModel(
      title: 'الرقية وعيادة المريض',
      category: ZikrCategories.ruqyahSick,
      imagePath: AppImages.quran,
      icon: Icons.healing_rounded,
    ),
    ZikrCategoryModel(
      title: 'المطر والرعد والريح',
      category: ZikrCategories.rainWind,
      imagePath: AppImages.morning,
      icon: Icons.thunderstorm_rounded,
    ),
    ZikrCategoryModel(
      title: AppStrings.of(AppConstants.context).travelZikr,
      category: ZikrCategories.travel,
      imagePath: AppImages.travel,
      icon: Icons.flight_takeoff_rounded,
    ),
    ZikrCategoryModel(
      title: 'أدعية اليوم والسنن',
      category: ZikrCategories.dailySunnah,
      imagePath: AppImages.quran,
      icon: Icons.auto_awesome_rounded,
    ),
    ZikrCategoryModel(
      title: 'جوامع الدعاء النبوي',
      category: ZikrCategories.comprehensiveDua,
      imagePath: AppImages.quran,
      icon: Icons.favorite_rounded,
    ),
    ZikrCategoryModel(
      title: AppStrings.of(AppConstants.context).hajZikr,
      category: ZikrCategories.haj,
      imagePath: AppImages.kaba,
      icon: Icons.location_city_rounded,
    ),
  ];

  final List<ZikrCategoryModel> zikrCategoryModelsAllahNames = [
    ZikrCategoryModel(
      title: AppStrings.of(AppConstants.context).allahNamesZikr,
      category: ZikrCategories.allahNames,
      imagePath: AppImages.quran,
      icon: Icons.stars_rounded,
    ),
  ];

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
