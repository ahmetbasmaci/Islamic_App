import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/prayer_auto_mute_config.dart';

/// Card inside AlarmPage controlling automatic silent mode around prayers,
/// displaying active mute status (with 1-tap unmute), DND access status, and
/// opening [PrayerAutoMuteSheet] for dynamic Iqamah & duration adjustments.
class PrayerAutoMuteCard extends StatelessWidget {
  const PrayerAutoMuteCard({
    super.key,
    required this.settings,
    required this.dndGranted,
    required this.isCurrentlyMuted,
    required this.onToggleEnabled,
    required this.onOpenCustomizer,
    required this.onRequestDndAccess,
    required this.onUnmuteNow,
  });

  final PrayerAutoMuteSettings settings;
  final bool dndGranted;
  final bool isCurrentlyMuted;
  final ValueChanged<bool> onToggleEnabled;
  final VoidCallback onOpenCustomizer;
  final VoidCallback onRequestDndAccess;
  final VoidCallback onUnmuteNow;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    final String subtitle;
    if (!settings.enabled) {
      subtitle = s.prayerAutoMuteSubtitleOff;
    } else if (settings.customizePerPrayer) {
      subtitle = s.prayerAutoMuteSummaryCustom;
    } else if (settings.defaultDelayMinutes == 0) {
      subtitle = s.prayerAutoMuteSummaryImmediate(
        settings.defaultDurationMinutes.localizedNumber(locale),
      );
    } else {
      subtitle = s.prayerAutoMuteSummaryDelayed(
        settings.defaultDelayMinutes.localizedNumber(locale),
        settings.defaultDurationMinutes.localizedNumber(locale),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpenCustomizer,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: settings.enabled ? primary.withValues(alpha: 0.35) : border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      settings.enabled
                          ? Icons.do_not_disturb_on_rounded
                          : Icons.do_not_disturb_on_outlined,
                      color: primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.prayerAutoMuteTitle,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: onBg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.35,
                            color: settings.enabled
                                ? primary
                                : onBg.withValues(alpha: 0.62),
                            fontWeight:
                                settings.enabled ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Switch.adaptive(
                    activeTrackColor: primary,
                    value: settings.enabled,
                    onChanged: onToggleEnabled,
                  ),
                ],
              ),
              if (isCurrentlyMuted) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: context.isDark ? 0.18 : 0.1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.volume_off_rounded, size: 17, color: primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.prayerAutoMuteActiveNowBanner,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: onBg,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: primary,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onUnmuteNow,
                        child: Text(
                          s.prayerAutoMuteUnmuteNow,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (settings.enabled && !dndGranted) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706)
                        .withValues(alpha: context.isDark ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: const Color(0xFFD97706).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_paused_rounded,
                        size: 17,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.prayerAutoMuteDndNeeded,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: onBg.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFD97706),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onRequestDndAccess,
                        child: Text(
                          s.prayerAutoMuteGrantDndBtn,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: primary,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  ),
                  onPressed: onOpenCustomizer,
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(
                    s.prayerAutoMuteCustomizeBtn,
                    style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Toggle card enabling instant shake-to-silence for Adhan and notifications.
class ShakeToSilenceCard extends StatelessWidget {
  const ShakeToSilenceCard({
    super.key,
    required this.enabled,
    required this.onChanged,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.vibration_rounded, color: primary, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.prayerShakeSilenceTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: onBg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.prayerShakeSilenceSubtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: onBg.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Switch.adaptive(
            activeTrackColor: primary,
            value: enabled,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
