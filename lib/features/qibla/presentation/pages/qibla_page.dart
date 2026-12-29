import 'dart:async';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/packages/location_detector/location_detector.dart';
import 'package:zad_almumin/core/services/offline_cities_catalog.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';

class QiblaPage extends StatefulWidget {
  const QiblaPage({
    super.key,
    required this.locationDetector,
    required this.localStorage,
  });

  final ILocationDetector locationDetector;
  final ILocalStorage localStorage;

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  static const double _makkahLat = 21.4225;
  static const double _makkahLng = 39.8262;

  double? _qiblaDirection;
  double? _latitude;
  double? _longitude;
  bool _usingFallbackMakkah = false;
  bool _loadingLocation = true;
  bool _wasAligned = false;

  @override
  void initState() {
    super.initState();
    _resolveCoordinates();
  }

  Future<void> _resolveCoordinates({bool forceRefresh = false}) async {
    setState(() => _loadingLocation = true);
    if (forceRefresh) {
      widget.locationDetector.clearCachedPosition();
    }

    double? lat;
    double? lng;
    try {
      final pos = await widget.locationDetector.currentPosition;
      if (pos != null) {
        lat = pos.latitude;
        lng = pos.longitude;
        await widget.localStorage.write(AppStorageKeys.lastKnownLatitude, lat);
        await widget.localStorage.write(AppStorageKeys.lastKnownLongitude, lng);
      }
    } catch (_) {}

    if (lat == null || lng == null) {
      final manualRaw = widget.localStorage.read(AppStorageKeys.manualPrayerCity);
      if (manualRaw is Map) {
        final city = OfflineCity.fromJson(manualRaw);
        lat = city.latitude;
        lng = city.longitude;
      }
    }
    if (lat == null || lng == null) {
      lat = widget.localStorage.read<double>(AppStorageKeys.lastKnownLatitude);
      lng = widget.localStorage.read<double>(AppStorageKeys.lastKnownLongitude);
    }

    final usingFallback = lat == null || lng == null;
    final resolvedLat = lat ?? _makkahLat;
    final resolvedLng = lng ?? _makkahLng;
    final direction = Qibla(Coordinates(resolvedLat, resolvedLng)).direction;

    if (!mounted) return;
    setState(() {
      _latitude = resolvedLat;
      _longitude = resolvedLng;
      _qiblaDirection = direction;
      _usingFallbackMakkah = usingFallback;
      _loadingLocation = false;
    });
  }

  double _normalizeDelta(double target, double heading) {
    var diff = (target - heading) % 360;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;
    return diff;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final success = context.themeColors.success;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return AppScaffold(
      title: s.prayerQiblaCompass,
      usePadding: false,
      actions: [
        IconButton(
          tooltip: s.prayerUpdateLocationTooltip,
          onPressed: _loadingLocation ? null : () => _resolveCoordinates(forceRefresh: true),
          icon: const Icon(Icons.my_location_rounded),
        ),
      ],
      body: _loadingLocation
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
          : StreamBuilder<CompassEvent>(
              stream: FlutterCompass.events,
              builder: (context, snapshot) {
                final heading = snapshot.data?.heading;
                final qiblaAngle = _qiblaDirection ?? 0.0;
                final hasSensor = heading != null && !heading.isNaN;
                final delta = hasSensor ? _normalizeDelta(qiblaAngle, heading) : 0.0;
                final isAligned = hasSensor && delta.abs() <= 4.5;

                if (isAligned && !_wasAligned) {
                  _wasAligned = true;
                  HapticFeedback.mediumImpact();
                } else if (!isAligned && _wasAligned) {
                  _wasAligned = false;
                }

                final activeAccent = isAligned ? success : primary;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_usingFallbackMakkah)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: context.themeColors.warning.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.location_off_outlined,
                                  color: context.themeColors.warning,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    s.prayerQiblaLocationWarning,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await widget.locationDetector
                                        .requestPermissionOrOpenSettings();
                                    await _resolveCoordinates(forceRefresh: true);
                                  },
                                  child: Text(s.prayerEnableAction),
                                ),
                              ],
                            ),
                          ),
                        ),
                      AppFadeSlideIn(
                        index: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isAligned ? success : border,
                              width: isAligned ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Semantics(
                                liveRegion: true,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: activeAccent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    !hasSensor
                                        ? s.prayerQiblaNoSensor
                                        : isAligned
                                            ? s.prayerQiblaAligned
                                            : (delta > 0
                                                ? s.prayerQiblaTurnRight(delta.abs().round())
                                                : s.prayerQiblaTurnLeft(delta.abs().round())),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: activeAccent,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                s.prayerQiblaAngleFromNorth(qiblaAngle.toStringAsFixed(1)),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: context.themeColors.onBackground.withValues(alpha: 0.72),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      AppFadeSlideIn(
                        index: 1,
                        child: Center(
                          child: SizedBox(
                            width: 290,
                            height: 290,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Fixed top alignment marker
                                Positioned(
                                  top: 0,
                                  child: Icon(
                                    Icons.arrow_drop_down_rounded,
                                    size: 32,
                                    color: activeAccent,
                                  ),
                                ),
                                // Rotating compass dial
                                Transform.rotate(
                                  angle: hasSensor ? -(heading * math.pi / 180) : 0,
                                  child: CustomPaint(
                                    size: const Size(254, 254),
                                    painter: _QiblaDialPainter(
                                      primary: primary,
                                      gold: secondary,
                                      surface: surface,
                                      border: border,
                                      textColor: context.themeColors.onBackground,
                                      northLabel: s.prayerCardinalNorth,
                                      eastLabel: s.prayerCardinalEast,
                                      southLabel: s.prayerCardinalSouth,
                                      westLabel: s.prayerCardinalWest,
                                      textDirection: Directionality.of(context),
                                    ),
                                  ),
                                ),
                                // Rotating Qibla Kaaba needle
                                Transform.rotate(
                                  angle: hasSensor
                                      ? ((qiblaAngle - heading) * math.pi / 180)
                                      : (qiblaAngle * math.pi / 180),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: activeAccent,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: activeAccent.withValues(alpha: 0.35),
                                              blurRadius: 12,
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.mosque_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      Container(
                                        width: 4,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [activeAccent, secondary],
                                          ),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ),
                                      const SizedBox(height: 76),
                                    ],
                                  ),
                                ),
                                // Center pivot cap
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: secondary, width: 3),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      AppFadeSlideIn(
                        index: 2,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.explore_outlined, color: secondary, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${s.prayerQiblaCalibrationTip}'
                                  '${_latitude != null ? '\n${s.prayerQiblaCoordinates(_latitude!.toStringAsFixed(3), _longitude!.toStringAsFixed(3))}' : ''}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: context.themeColors.onBackground.withValues(alpha: 0.72),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  const _QiblaDialPainter({
    required this.primary,
    required this.gold,
    required this.surface,
    required this.border,
    required this.textColor,
    required this.northLabel,
    required this.eastLabel,
    required this.southLabel,
    required this.westLabel,
    required this.textDirection,
  });

  final Color primary;
  final Color gold;
  final Color surface;
  final Color border;
  final Color textColor;
  final String northLabel;
  final String eastLabel;
  final String southLabel;
  final String westLabel;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.drawCircle(center, radius, Paint()..color = surface);
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      center,
      radius - 14,
      Paint()
        ..color = gold.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Draw 72 compass ticks (every 5 degrees)
    for (int deg = 0; deg < 360; deg += 5) {
      final isMajor = deg % 30 == 0;
      final isCardinal = deg % 90 == 0;
      final rad = (deg - 90) * math.pi / 180;
      final outer = radius - 4;
      final inner = outer - (isCardinal ? 14 : (isMajor ? 9 : 5));
      final p1 = Offset(center.dx + outer * math.cos(rad), center.dy + outer * math.sin(rad));
      final p2 = Offset(center.dx + inner * math.cos(rad), center.dy + inner * math.sin(rad));
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isCardinal
              ? primary
              : textColor.withValues(alpha: isMajor ? 0.55 : 0.25)
          ..strokeWidth = isCardinal ? 2.2 : (isMajor ? 1.4 : 0.9),
      );
    }

    // Draw localized cardinal labels
    final labels = [
      (0, northLabel),
      (90, eastLabel),
      (180, southLabel),
      (270, westLabel),
    ];
    for (final (deg, label) in labels) {
      final rad = (deg - 90) * math.pi / 180;
      final r = radius - 30;
      final pos = Offset(center.dx + r * math.cos(rad), center.dy + r * math.sin(rad));
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: deg == 0 ? primary : textColor.withValues(alpha: 0.78),
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: textDirection,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.surface != surface ||
      oldDelegate.northLabel != northLabel ||
      oldDelegate.eastLabel != eastLabel ||
      oldDelegate.southLabel != southLabel ||
      oldDelegate.westLabel != westLabel ||
      oldDelegate.textDirection != textDirection;
}
