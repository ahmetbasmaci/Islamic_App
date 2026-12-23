import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/prayer_auto_mute_config.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/pray_times/data/models/current_day_pray_detailes_model.dart';
import 'package:zad_almumin/features/pray_times/data/models/time.dart';

/// Dynamic bottom sheet allowing the user to configure automatic phone silencing
/// after Adhan: post-Adhan Iqamah start delay (default 0m = right after Adhan),
/// mute duration before auto-unmute (default 20m), and optional per-prayer
/// customization with a real-time daily schedule preview.
class PrayerAutoMuteSheet extends StatefulWidget {
  const PrayerAutoMuteSheet({
    super.key,
    required this.initialSettings,
    required this.todayPrayers,
    required this.dndGranted,
    required this.onRequestDndAccess,
    required this.onSave,
  });

  final PrayerAutoMuteSettings initialSettings;
  final CurrentDayPrayDetailesModel? todayPrayers;
  final bool dndGranted;
  final VoidCallback onRequestDndAccess;
  final ValueChanged<PrayerAutoMuteSettings> onSave;

  static Future<void> show(
    BuildContext context, {
    required PrayerAutoMuteSettings initialSettings,
    required CurrentDayPrayDetailesModel? todayPrayers,
    required bool dndGranted,
    required VoidCallback onRequestDndAccess,
    required ValueChanged<PrayerAutoMuteSettings> onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PrayerAutoMuteSheet(
        initialSettings: initialSettings,
        todayPrayers: todayPrayers,
        dndGranted: dndGranted,
        onRequestDndAccess: onRequestDndAccess,
        onSave: onSave,
      ),
    );
  }

  @override
  State<PrayerAutoMuteSheet> createState() => _PrayerAutoMuteSheetState();
}

class _PrayerAutoMuteSheetState extends State<PrayerAutoMuteSheet> {
  static const List<int> _delayPresets = [0, 5, 10, 15, 20, 25];
  static const List<int> _durationPresets = [10, 15, 20, 30, 45];

  late PrayerAutoMuteSettings _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialSettings;
  }

  Time? _adhanTimeFor(PrayTimeType type) {
    final day = widget.todayPrayers;
    if (day == null) return null;
    final t = switch (type) {
      PrayTimeType.fajr => day.fajrTimeModel.time,
      PrayTimeType.duhr => day.duhrTimeModel.time,
      PrayTimeType.asr => day.asrTimeModel.time,
      PrayTimeType.maghrib => day.maghripTimeModel.time,
      PrayTimeType.isha => day.ishaTimeModel.time,
      _ => Time.empty(),
    };
    if (t.hour == 0 && t.minute == 0) return null;
    return t;
  }

  String _prayerName(AppStrings s, PrayTimeType type) {
    return switch (type) {
      PrayTimeType.fajr => s.fajr,
      PrayTimeType.duhr => s.duhr,
      PrayTimeType.asr => s.asr,
      PrayTimeType.maghrib => s.maghrib,
      PrayTimeType.isha => s.isha,
      _ => '',
    };
  }

  String _formatClock(Time t, String locale) {
    final zero = locale == 'ar' ? '٠' : '0';
    final hh = t.hour.localizedNumber(locale).padLeft(2, zero);
    final mm = t.minute.localizedNumber(locale).padLeft(2, zero);
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Row(
                  children: [
                    Icon(Icons.do_not_disturb_on_outlined, color: primary, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.prayerAutoMuteSheetTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: onBg.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.prayerAutoMuteSheetDesc,
                        style: TextStyle(
                          fontSize: 12.2,
                          height: 1.45,
                          color: onBg.withValues(alpha: 0.68),
                        ),
                      ),
                      if (!widget.dndGranted) ...[
                        const SizedBox(height: 12),
                        _buildDndBanner(context, s),
                      ],
                      const SizedBox(height: 16),
                      _buildDurationControlCard(
                        context: context,
                        title: s.prayerAutoMuteDelayLabel,
                        value: _draft.defaultDelayMinutes,
                        min: PrayerMuteWindowConfig.minDelayMinutes,
                        max: PrayerMuteWindowConfig.maxDelayMinutes,
                        presets: _delayPresets,
                        formatValue: (v) => v == 0
                            ? s.prayerAutoMuteImmediateChip
                            : s.prayerAutoMuteMinutesShort(v.localizedNumber(locale)),
                        onChanged: (val) {
                          setState(() => _draft = _draft.copyWith(defaultDelayMinutes: val));
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildDurationControlCard(
                        context: context,
                        title: s.prayerAutoMuteDurationLabel,
                        value: _draft.defaultDurationMinutes,
                        min: PrayerMuteWindowConfig.minDurationMinutes,
                        max: PrayerMuteWindowConfig.maxDurationMinutes,
                        presets: _durationPresets,
                        formatValue: (v) =>
                            s.prayerAutoMuteMinutesShort(v.localizedNumber(locale)),
                        onChanged: (val) {
                          setState(() => _draft = _draft.copyWith(defaultDurationMinutes: val));
                        },
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.prayerAutoMutePerPrayerToggle,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: onBg,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.prayerAutoMutePerPrayerSub,
                                    style: TextStyle(
                                      fontSize: 11.2,
                                      height: 1.35,
                                      color: onBg.withValues(alpha: 0.62),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              activeTrackColor: primary,
                              value: _draft.customizePerPrayer,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (v) {
                                    // Seed overrides with current defaults when enabling
                                    final seeded = <PrayTimeType, PrayerMuteWindowConfig>{
                                      for (final p in PrayerAutoMuteSettings.supportedPrayers)
                                        p: _draft.perPrayerOverrides[p] ??
                                            PrayerMuteWindowConfig(
                                              enabled: true,
                                              delayAfterAdhanMinutes: _draft.defaultDelayMinutes,
                                              muteDurationMinutes: _draft.defaultDurationMinutes,
                                            ),
                                    };
                                    _draft = _draft.copyWith(
                                      customizePerPrayer: true,
                                      perPrayerOverrides: seeded,
                                    );
                                  } else {
                                    _draft = _draft.copyWith(customizePerPrayer: false);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      if (_draft.customizePerPrayer) ...[
                        const SizedBox(height: 10),
                        _buildPerPrayerOverridesList(context, s, locale),
                      ],
                      if (widget.todayPrayers != null) ...[
                        const SizedBox(height: 14),
                        _buildLivePreviewSection(context, s, locale),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final saved = _draft.copyWith(enabled: true);
                      Navigator.of(context).pop();
                      widget.onSave(saved);
                    },
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: Text(s.prayerAutoMuteSaveBtn),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDndBanner(BuildContext context, AppStrings s) {
    const warn = Color(0xFFD97706);
    final onBg = context.themeColors.onBackground;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: warn.withValues(alpha: context.isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warn.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_paused_rounded, color: warn, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              s.prayerAutoMuteDndNeeded,
              style: TextStyle(fontSize: 11.8, height: 1.35, color: onBg.withValues(alpha: 0.85)),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: warn,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: widget.onRequestDndAccess,
            child: Text(
              s.prayerAutoMuteGrantDndBtn,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationControlCard({
    required BuildContext context,
    required String title,
    required int value,
    required int min,
    required int max,
    required List<int> presets,
    required String Function(int) formatValue,
    required ValueChanged<int> onChanged,
  }) {
    final primary = context.themeColors.primary;
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: onBg),
                ),
              ),
              _miniStepBtn(
                context: context,
                icon: Icons.remove_rounded,
                enabled: value > min,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged((value - 1).clamp(min, max));
                },
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 74),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  formatValue(value),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: primary),
                ),
              ),
              _miniStepBtn(
                context: context,
                icon: Icons.add_rounded,
                enabled: value < max,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged((value + 1).clamp(min, max));
                },
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3.2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5),
            ),
            child: Slider(
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: max - min,
              value: value.clamp(min, max).toDouble(),
              activeColor: primary,
              onChanged: (d) => onChanged(d.round()),
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: presets.map((p) {
              final selected = value == p;
              return ChoiceChip(
                visualDensity: VisualDensity.compact,
                selected: selected,
                selectedColor: primary.withValues(alpha: 0.18),
                side: BorderSide(color: selected ? primary : border),
                label: Text(
                  formatValue(p),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? primary : onBg.withValues(alpha: 0.78),
                  ),
                ),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onChanged(p);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPerPrayerOverridesList(
    BuildContext context,
    AppStrings s,
    String locale,
  ) {
    final primary = context.themeColors.primary;
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        children: List.generate(PrayerAutoMuteSettings.supportedPrayers.length, (i) {
          final p = PrayerAutoMuteSettings.supportedPrayers[i];
          final win = _draft.effectiveWindowFor(p);
          final isLast = i == PrayerAutoMuteSettings.supportedPrayers.length - 1;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          visualDensity: VisualDensity.compact,
                          activeColor: primary,
                          value: win.enabled,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _draft = _draft.withPrayerOverride(
                                p,
                                win.copyWith(enabled: v ?? true),
                              );
                            });
                          },
                        ),
                        Expanded(
                          child: Text(
                            _prayerName(s, p),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: win.enabled ? onBg : onBg.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (win.enabled)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 10, end: 4, top: 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: _compactInlineStepper(
                                context: context,
                                label: s.prayerAutoMuteDelayShort,
                                valueText: win.delayAfterAdhanMinutes == 0
                                    ? s.prayerAutoMuteMinutesShort(0.localizedNumber(locale))
                                    : '+${s.prayerAutoMuteMinutesShort(win.delayAfterAdhanMinutes.localizedNumber(locale))}',
                                canMinus: win.delayAfterAdhanMinutes >
                                    PrayerMuteWindowConfig.minDelayMinutes,
                                canPlus: win.delayAfterAdhanMinutes <
                                    PrayerMuteWindowConfig.maxDelayMinutes,
                                onMinus: () => setState(() {
                                  _draft = _draft.withPrayerOverride(
                                    p,
                                    win.copyWith(
                                      delayAfterAdhanMinutes: win.delayAfterAdhanMinutes - 1,
                                    ),
                                  );
                                }),
                                onPlus: () => setState(() {
                                  _draft = _draft.withPrayerOverride(
                                    p,
                                    win.copyWith(
                                      delayAfterAdhanMinutes: win.delayAfterAdhanMinutes + 1,
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _compactInlineStepper(
                                context: context,
                                label: s.prayerAutoMuteDurationShort,
                                valueText: s.prayerAutoMuteMinutesShort(
                                  win.muteDurationMinutes.localizedNumber(locale),
                                ),
                                canMinus: win.muteDurationMinutes >
                                    PrayerMuteWindowConfig.minDurationMinutes,
                                canPlus: win.muteDurationMinutes <
                                    PrayerMuteWindowConfig.maxDurationMinutes,
                                onMinus: () => setState(() {
                                  _draft = _draft.withPrayerOverride(
                                    p,
                                    win.copyWith(
                                      muteDurationMinutes: win.muteDurationMinutes - 1,
                                    ),
                                  );
                                }),
                                onPlus: () => setState(() {
                                  _draft = _draft.withPrayerOverride(
                                    p,
                                    win.copyWith(
                                      muteDurationMinutes: win.muteDurationMinutes + 1,
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (!isLast) Divider(height: 1, indent: 12, endIndent: 12, color: border),
            ],
          );
        }),
      ),
    );
  }

  Widget _compactInlineStepper({
    required BuildContext context,
    required String label,
    required String valueText,
    required bool canMinus,
    required bool canPlus,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    final onBg = context.themeColors.onBackground;
    final primary = context.themeColors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10.8, color: onBg.withValues(alpha: 0.62)),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            _miniStepBtn(
              context: context,
              icon: Icons.remove_rounded,
              enabled: canMinus,
              size: 26,
              onTap: () {
                HapticFeedback.selectionClick();
                onMinus();
              },
            ),
            Expanded(
              child: Text(
                valueText,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: primary),
              ),
            ),
            _miniStepBtn(
              context: context,
              icon: Icons.add_rounded,
              enabled: canPlus,
              size: 26,
              onTap: () {
                HapticFeedback.selectionClick();
                onPlus();
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLivePreviewSection(
    BuildContext context,
    AppStrings s,
    String locale,
  ) {
    final primary = context.themeColors.primary;
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    final previewRows = <Widget>[];
    for (final p in PrayerAutoMuteSettings.supportedPrayers) {
      final adhanTime = _adhanTimeFor(p);
      final win = _draft.effectiveWindowFor(p);
      if (adhanTime == null || !win.enabled) continue;
      final (start, end) = _draft.computeMuteRange(adhanTime, p);
      previewRows.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: context.isDark ? 0.12 : 0.07),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _prayerName(s, p),
                style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800, color: primary),
              ),
              const SizedBox(width: 6),
              Text(
                '${_formatClock(start, locale)} ← ${_formatClock(end, locale)}',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: onBg),
              ),
            ],
          ),
        ),
      );
    }

    if (previewRows.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 16, color: primary),
              const SizedBox(width: 6),
              Text(
                s.prayerAutoMutePreviewTitle,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: onBg),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: previewRows,
          ),
        ],
      ),
    );
  }

  Widget _miniStepBtn({
    required BuildContext context,
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
    double size = 30,
  }) {
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: enabled ? onTap : null,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: enabled
                ? primary.withValues(alpha: 0.11)
                : onBg.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: size * 0.56,
            color: enabled ? primary : onBg.withValues(alpha: 0.28),
          ),
        ),
      ),
    );
  }
}
