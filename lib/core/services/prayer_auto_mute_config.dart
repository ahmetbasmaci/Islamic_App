import 'package:equatable/equatable.dart';

import '../../features/pray_times/data/models/time.dart';
import '../packages/local_storage/local_storage.dart';
import '../utils/enums/enums.dart';
import '../utils/resources/app_storage_keys.dart';

/// Per-prayer auto-mute window configuration (Iqamah delay after Adhan + mute duration).
class PrayerMuteWindowConfig extends Equatable {
  static const int minDelayMinutes = 0;
  static const int maxDelayMinutes = 45;
  static const int minDurationMinutes = 5;
  static const int maxDurationMinutes = 90;

  static const int defaultDelayMinutes = 0;
  static const int defaultDurationMinutes = 20;

  final bool enabled;
  final int delayAfterAdhanMinutes;
  final int muteDurationMinutes;

  const PrayerMuteWindowConfig({
    this.enabled = true,
    this.delayAfterAdhanMinutes = defaultDelayMinutes,
    this.muteDurationMinutes = defaultDurationMinutes,
  });

  PrayerMuteWindowConfig copyWith({
    bool? enabled,
    int? delayAfterAdhanMinutes,
    int? muteDurationMinutes,
  }) {
    return PrayerMuteWindowConfig(
      enabled: enabled ?? this.enabled,
      delayAfterAdhanMinutes: (delayAfterAdhanMinutes ?? this.delayAfterAdhanMinutes)
          .clamp(minDelayMinutes, maxDelayMinutes),
      muteDurationMinutes: (muteDurationMinutes ?? this.muteDurationMinutes)
          .clamp(minDurationMinutes, maxDurationMinutes),
    );
  }

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'delayAfterAdhanMinutes': delayAfterAdhanMinutes,
        'muteDurationMinutes': muteDurationMinutes,
      };

  factory PrayerMuteWindowConfig.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const PrayerMuteWindowConfig();
    final delay = (map['delayAfterAdhanMinutes'] as num?)?.toInt() ?? defaultDelayMinutes;
    final duration = (map['muteDurationMinutes'] as num?)?.toInt() ?? defaultDurationMinutes;
    return PrayerMuteWindowConfig(
      enabled: map['enabled'] as bool? ?? true,
      delayAfterAdhanMinutes: delay.clamp(minDelayMinutes, maxDelayMinutes),
      muteDurationMinutes: duration.clamp(minDurationMinutes, maxDurationMinutes),
    );
  }

  @override
  List<Object?> get props => [enabled, delayAfterAdhanMinutes, muteDurationMinutes];
}

/// Complete user configuration for automatic phone muting around daily prayers.
class PrayerAutoMuteSettings extends Equatable {
  static const List<PrayTimeType> supportedPrayers = [
    PrayTimeType.fajr,
    PrayTimeType.duhr,
    PrayTimeType.asr,
    PrayTimeType.maghrib,
    PrayTimeType.isha,
  ];

  final bool enabled;
  final int defaultDelayMinutes;
  final int defaultDurationMinutes;
  final bool customizePerPrayer;
  final Map<PrayTimeType, PrayerMuteWindowConfig> perPrayerOverrides;

  const PrayerAutoMuteSettings({
    this.enabled = false,
    this.defaultDelayMinutes = PrayerMuteWindowConfig.defaultDelayMinutes,
    this.defaultDurationMinutes = PrayerMuteWindowConfig.defaultDurationMinutes,
    this.customizePerPrayer = false,
    this.perPrayerOverrides = const {},
  });

  factory PrayerAutoMuteSettings.defaults() => PrayerAutoMuteSettings(
        enabled: false,
        defaultDelayMinutes: PrayerMuteWindowConfig.defaultDelayMinutes,
        defaultDurationMinutes: PrayerMuteWindowConfig.defaultDurationMinutes,
        customizePerPrayer: false,
        perPrayerOverrides: {
          for (final p in supportedPrayers) p: const PrayerMuteWindowConfig(),
        },
      );

  /// Returns the effective mute window for [prayer], respecting global defaults
  /// unless [customizePerPrayer] is enabled.
  PrayerMuteWindowConfig effectiveWindowFor(PrayTimeType prayer) {
    if (!customizePerPrayer) {
      return PrayerMuteWindowConfig(
        enabled: true,
        delayAfterAdhanMinutes: defaultDelayMinutes,
        muteDurationMinutes: defaultDurationMinutes,
      );
    }
    return perPrayerOverrides[prayer] ??
        PrayerMuteWindowConfig(
          enabled: true,
          delayAfterAdhanMinutes: defaultDelayMinutes,
          muteDurationMinutes: defaultDurationMinutes,
        );
  }

  /// Computes `(muteStartTime, unmuteEndTime)` for a given [adhanTime] with clean
  /// 24-hour midnight wrap-around.
  (Time start, Time end) computeMuteRange(Time adhanTime, PrayTimeType prayer) {
    final win = effectiveWindowFor(prayer);
    final baseMins = (adhanTime.hour * 60) + adhanTime.minute;
    final startTotal = (baseMins + win.delayAfterAdhanMinutes) % (24 * 60);
    final endTotal = (startTotal + win.muteDurationMinutes) % (24 * 60);
    return (
      Time(hour: startTotal ~/ 60, minute: startTotal % 60),
      Time(hour: endTotal ~/ 60, minute: endTotal % 60),
    );
  }

  PrayerAutoMuteSettings copyWith({
    bool? enabled,
    int? defaultDelayMinutes,
    int? defaultDurationMinutes,
    bool? customizePerPrayer,
    Map<PrayTimeType, PrayerMuteWindowConfig>? perPrayerOverrides,
  }) {
    return PrayerAutoMuteSettings(
      enabled: enabled ?? this.enabled,
      defaultDelayMinutes: (defaultDelayMinutes ?? this.defaultDelayMinutes).clamp(
        PrayerMuteWindowConfig.minDelayMinutes,
        PrayerMuteWindowConfig.maxDelayMinutes,
      ),
      defaultDurationMinutes: (defaultDurationMinutes ?? this.defaultDurationMinutes).clamp(
        PrayerMuteWindowConfig.minDurationMinutes,
        PrayerMuteWindowConfig.maxDurationMinutes,
      ),
      customizePerPrayer: customizePerPrayer ?? this.customizePerPrayer,
      perPrayerOverrides: perPrayerOverrides ?? this.perPrayerOverrides,
    );
  }

  PrayerAutoMuteSettings withPrayerOverride(
    PrayTimeType prayer,
    PrayerMuteWindowConfig config,
  ) {
    final next = Map<PrayTimeType, PrayerMuteWindowConfig>.from(perPrayerOverrides);
    next[prayer] = config;
    return copyWith(perPrayerOverrides: next);
  }

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'defaultDelayMinutes': defaultDelayMinutes,
        'defaultDurationMinutes': defaultDurationMinutes,
        'customizePerPrayer': customizePerPrayer,
        'perPrayerOverrides': {
          for (final p in supportedPrayers)
            p.name: (perPrayerOverrides[p] ??
                    PrayerMuteWindowConfig(
                      enabled: true,
                      delayAfterAdhanMinutes: defaultDelayMinutes,
                      muteDurationMinutes: defaultDurationMinutes,
                    ))
                .toMap(),
        },
      };

  factory PrayerAutoMuteSettings.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return PrayerAutoMuteSettings.defaults();
    final delay = ((map['defaultDelayMinutes'] as num?)?.toInt() ??
            PrayerMuteWindowConfig.defaultDelayMinutes)
        .clamp(
      PrayerMuteWindowConfig.minDelayMinutes,
      PrayerMuteWindowConfig.maxDelayMinutes,
    );
    final duration = ((map['defaultDurationMinutes'] as num?)?.toInt() ??
            PrayerMuteWindowConfig.defaultDurationMinutes)
        .clamp(
      PrayerMuteWindowConfig.minDurationMinutes,
      PrayerMuteWindowConfig.maxDurationMinutes,
    );

    final rawOverrides = map['perPrayerOverrides'];
    final overridesMap = <PrayTimeType, PrayerMuteWindowConfig>{};
    for (final p in supportedPrayers) {
      if (rawOverrides is Map && rawOverrides[p.name] is Map) {
        overridesMap[p] =
            PrayerMuteWindowConfig.fromMap(rawOverrides[p.name] as Map<dynamic, dynamic>);
      } else {
        overridesMap[p] = PrayerMuteWindowConfig(
          enabled: true,
          delayAfterAdhanMinutes: delay,
          muteDurationMinutes: duration,
        );
      }
    }

    return PrayerAutoMuteSettings(
      enabled: map['enabled'] as bool? ?? false,
      defaultDelayMinutes: delay,
      defaultDurationMinutes: duration,
      customizePerPrayer: map['customizePerPrayer'] as bool? ?? false,
      perPrayerOverrides: overridesMap,
    );
  }

  static PrayerAutoMuteSettings readFrom(ILocalStorage? storage) {
    try {
      final raw = storage?.read(AppStorageKeys.prayerAutoMuteSettings);
      if (raw is Map) {
        return PrayerAutoMuteSettings.fromMap(raw);
      }
    } catch (_) {}
    return PrayerAutoMuteSettings.defaults();
  }

  static Future<void> writeTo(
    ILocalStorage? storage,
    PrayerAutoMuteSettings settings,
  ) async {
    try {
      await storage?.write(AppStorageKeys.prayerAutoMuteSettings, settings.toMap());
    } catch (_) {}
  }

  @override
  List<Object?> get props => [
        enabled,
        defaultDelayMinutes,
        defaultDurationMinutes,
        customizePerPrayer,
        perPrayerOverrides,
      ];
}
