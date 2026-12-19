import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../pray_times/data/models/time.dart';
import '../../../pray_times/presentation/cubit/pray_times_cubit.dart';
import '../cubit/alarm_cubit.dart';
import '../../data/models/alarm_model.dart';
import '../../data/models/alarm_part_model.dart';

class AlarmCategoryPart extends StatelessWidget {
  const AlarmCategoryPart({super.key, required this.alarmPartModel});
  final AlarmPartModel alarmPartModel;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 6, bottom: 8),
            child: Row(
              children: [
                Image.asset(alarmPartModel.imagePath, width: 22, height: 22),
                const SizedBox(width: 8),
                Text(
                  alarmPartModel.title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Column(
              children: List.generate(alarmPartModel.alarmModels.length, (i) {
                final model = alarmPartModel.alarmModels[i];
                final isLast = i == alarmPartModel.alarmModels.length - 1;
                return Column(
                  children: [
                    _alarmItem(context, model),
                    if (!isLast) Divider(height: 1, indent: 16, endIndent: 16, color: border),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _alarmItem(BuildContext context, AlarmModel alarmModel) {
    final primary = context.themeColors.primary;
    final prayCubit = context.read<PrayTimesCubit>();
    String? subtitle;
    if (alarmModel is PeriodicAlarmModel) {
      if (alarmModel.alarmType.isAdhanType) {
        final prayTime = _prayTimeForAlarm(prayCubit, alarmModel.alarmType);
        if (prayTime.isNotEmpty && prayTime != '00:00') {
          subtitle = 'وقت الأذان اليوم: $prayTime';
        }
      } else if (alarmModel.alarmType == AlarmType.morningAzkar) {
        final fajrTime = prayCubit.getPrayTimeByType(PrayTimeType.fajr);
        subtitle = (fajrTime.isNotEmpty && fajrTime != '00:00')
            ? 'تلقائي مع أذان الفجر ($fajrTime)'
            : 'تلقائي مع أذان الفجر';
      } else if (alarmModel.alarmType == AlarmType.eveningAzkar) {
        final asrTime = prayCubit.getPrayTimeByType(PrayTimeType.asr);
        subtitle = (asrTime.isNotEmpty && asrTime != '00:00')
            ? 'تلقائي مع أذان العصر ($asrTime)'
            : 'تلقائي مع أذان العصر';
      } else {
        final hh = alarmModel.time.hour.toString().padLeft(2, '0');
        final mm = alarmModel.time.minute.toString().padLeft(2, '0');
        subtitle = 'الوقت: $hh:$mm';
      }
    } else if (alarmModel is RepeatedAlarmModel) {
      subtitle = 'التكرار: ${alarmModel.repeatAlarmType.translatedName}';
    }

    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8, top: 2, bottom: 2),
      title: Text(
        alarmModel.title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: context.themeColors.onBackground,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: alarmModel.isActive
                    ? primary
                    : context.themeColors.onBackground.withValues(alpha: 0.55),
              ),
            )
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _alarmSettingsButton(context, alarmModel),
          Switch.adaptive(
            activeTrackColor: primary,
            value: alarmModel.isActive,
            onChanged: (_) => context.read<AlarmCubit>().triggerAlarmActivation(
                  alarmModel,
                  todayPrayers: prayCubit.state.currentDayPrayDetailesModel,
                ),
          ),
        ],
      ),
    );
  }

  String _prayTimeForAlarm(PrayTimesCubit cubit, AlarmType type) {
    switch (type) {
      case AlarmType.fajrAdhan:
        return cubit.getPrayTimeByType(PrayTimeType.fajr);
      case AlarmType.duhrAdhan:
        return cubit.getPrayTimeByType(PrayTimeType.duhr);
      case AlarmType.asrAdhan:
        return cubit.getPrayTimeByType(PrayTimeType.asr);
      case AlarmType.maghribAdhan:
        return cubit.getPrayTimeByType(PrayTimeType.maghrib);
      case AlarmType.ishaAdhan:
        return cubit.getPrayTimeByType(PrayTimeType.isha);
      default:
        return '';
    }
  }

  Widget _alarmSettingsButton(BuildContext context, AlarmModel alarmModel) {
    if (alarmModel is PeriodicAlarmModel) {
      if (alarmModel.alarmType.isAdhanType ||
          alarmModel.alarmType == AlarmType.morningAzkar ||
          alarmModel.alarmType == AlarmType.eveningAzkar) {
        return const SizedBox.shrink();
      }
      return IconButton(
        tooltip: 'تغيير الوقت',
        icon: Icon(
          Icons.schedule_rounded,
          size: 20,
          color: alarmModel.isActive
              ? context.themeColors.primary
              : context.themeColors.onBackground.withValues(alpha: 0.45),
        ),
        onPressed: () async {
          final newTime = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(
              hour: alarmModel.time.hour,
              minute: alarmModel.time.minute,
            ),
          );
          if (newTime == null || !context.mounted) return;
          context.read<AlarmCubit>().updateAlarmTime(
                alarmModel,
                Time(hour: newTime.hour, minute: newTime.minute),
              );
        },
      );
    }

    final repeated = alarmModel as RepeatedAlarmModel;
    return AppModernIconMenu<RepeatAlarmType>(
      tooltip: 'تكرار التنبيه',
      menuTitle: 'تكرار التنبيه',
      selectedValue: repeated.repeatAlarmType,
      icon: const Icon(Icons.tune_rounded, size: 20),
      minMenuWidth: 200,
      onSelected: (value) {
        context.read<AlarmCubit>().updateAlarmRepeated(repeated, value);
      },
      items: RepeatAlarmType.values
          .map(
            (e) => AppModernDropdownItem<RepeatAlarmType>(
              value: e,
              label: e.translatedName,
            ),
          )
          .toList(),
    );
  }
}
