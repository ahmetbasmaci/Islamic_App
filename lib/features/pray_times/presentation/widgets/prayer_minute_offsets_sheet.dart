import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';

/// Reusable inline stepper list + standalone modal bottom sheet allowing the user
/// to advance (+1..+5 min) or delay (-1..-5 min) each of the 5 daily prayers.
class PrayerMinuteOffsetsEditor extends StatelessWidget {
  const PrayerMinuteOffsetsEditor({
    super.key,
    required this.offsets,
    required this.onChanged,
    required this.onResetAll,
  });

  final Map<PrayTimeType, int> offsets;
  final void Function(PrayTimeType type, int newValue) onChanged;
  final VoidCallback onResetAll;

  static const _prayers = [
    (type: PrayTimeType.fajr, label: 'الفجر'),
    (type: PrayTimeType.duhr, label: 'الظهر'),
    (type: PrayTimeType.asr, label: 'العصر'),
    (type: PrayTimeType.maghrib, label: 'المغرب'),
    (type: PrayTimeType.isha, label: 'العشاء'),
  ];

  static Future<void> showSheet(BuildContext context) async {
    final cubit = context.read<PrayTimesCubit>();
    final localOffsets = Map<PrayTimeType, int>.from(cubit.prayerMinuteOffsets);

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final surface = AppThemes.cardSurface(context.theme.brightness);
            final primary = context.themeColors.primary;
            return Directionality(
              textDirection: TextDirection.rtl,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Icon(Icons.more_time_rounded, color: primary, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'تعديل دقائق الأذان يدوياً (±٥ دقائق)',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'قدّم أو أخّر وقت كل صلاة حتى ٥ دقائق لمطابقة توقيت المسجد في مدينتك.',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.themeColors.onBackground.withValues(alpha: 0.65),
                        ),
                      ),
                      const SizedBox(height: 12),
                      PrayerMinuteOffsetsEditor(
                        offsets: localOffsets,
                        onChanged: (type, val) {
                          setModalState(() => localOffsets[type] = val);
                        },
                        onResetAll: () {
                          setModalState(() {
                            for (final p in _prayers) {
                              localOffsets[p.type] = 0;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.of(sheetContext).pop();
                          await cubit.updatePrayerMinuteOffsets(localOffsets);
                          ToatsHelper.show('تم حفظ تعديلات الأذان وتحديث المنبهات وشريط الإشعارات');
                        },
                        child: const Text('حفظ التعديلات'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;
    final hasAny = offsets.values.any((v) => v != 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasAny)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: primary,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                onResetAll();
              },
              icon: const Icon(Icons.restart_alt_rounded, size: 17),
              label: const Text('إعادة ضبط الكل (٠)'),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Column(
            children: List.generate(_prayers.length, (i) {
              final item = _prayers[i];
              final val = offsets[item.type] ?? 0;
              final isLast = i == _prayers.length - 1;
              final labelText = val == 0
                  ? '٠ د'
                  : (val > 0 ? '+${val.arabicNumber} د' : '-${val.abs().arabicNumber} د');

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: onBg,
                            ),
                          ),
                        ),
                        _stepperBtn(
                          context: context,
                          icon: Icons.remove_rounded,
                          enabled: val > PrayTimesCubit.minPrayerMinuteOffset,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onChanged(item.type, val - 1);
                          },
                        ),
                        Container(
                          width: 62,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: val == 0
                                ? onBg.withValues(alpha: 0.05)
                                : primary.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            labelText,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: val == 0 ? onBg.withValues(alpha: 0.65) : primary,
                            ),
                          ),
                        ),
                        _stepperBtn(
                          context: context,
                          icon: Icons.add_rounded,
                          enabled: val < PrayTimesCubit.maxPrayerMinuteOffset,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onChanged(item.type, val + 1);
                          },
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) Divider(height: 1, indent: 12, endIndent: 12, color: border),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _stepperBtn({
    required BuildContext context,
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: enabled
                ? primary.withValues(alpha: 0.1)
                : onBg.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled ? primary : onBg.withValues(alpha: 0.28),
          ),
        ),
      ),
    );
  }
}
