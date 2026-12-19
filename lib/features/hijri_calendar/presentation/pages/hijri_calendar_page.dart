import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/services/hijri_calendar_service.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';

/// Interactive offline Hijri Calendar highlighting Today, the White Days
/// (الأيام البيض: 13, 14, 15 Hijri), and major Islamic occasions, with quick
/// navigation to the White Days fasting alarm in [AlarmPage].
class HijriCalendarPage extends StatefulWidget {
  const HijriCalendarPage({super.key});

  @override
  State<HijriCalendarPage> createState() => _HijriCalendarPageState();
}

class _HijriCalendarPageState extends State<HijriCalendarPage> {
  late final HijriDate _todayHijri;
  late int _viewYear;
  late int _viewMonth;

  @override
  void initState() {
    super.initState();
    _todayHijri = HijriCalendarService.gregorianToHijri(DateTime.now());
    _viewYear = _todayHijri.year;
    _viewMonth = _todayHijri.month;
  }

  void _shiftMonth(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _viewMonth += delta;
      if (_viewMonth > 12) {
        _viewMonth = 1;
        _viewYear++;
      } else if (_viewMonth < 1) {
        _viewMonth = 12;
        _viewYear--;
      }
    });
  }

  void _jumpToToday() {
    HapticFeedback.selectionClick();
    setState(() {
      _viewYear = _todayHijri.year;
      _viewMonth = _todayHijri.month;
    });
  }

  String _formatGregorianShort(DateTime d, AppStrings s, String locale) {
    final months = HijriCalendarService.gregorianMonthNames(s);
    return s.prayerDayMonthShort(d.day.localizedNumber(locale), months[d.month - 1]);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final onBg = context.themeColors.onBackground;

    final now = DateTime.now();
    final gregMonths = HijriCalendarService.gregorianMonthNames(s);
    final viewMonthName = HijriCalendarService.monthName(_viewMonth, strings: s);
    final weekdays = HijriCalendarService.weekdayShortLabels(strings: s);

    final daysCount = HijriCalendarService.daysInHijriMonth(_viewYear, _viewMonth);
    final firstDayGreg = HijriCalendarService.hijriToGregorian(_viewYear, _viewMonth, 1);
    final lastDayGreg = HijriCalendarService.hijriToGregorian(_viewYear, _viewMonth, daysCount);
    // DateTime.weekday: Mon=1..Sat=6, Sun=7 -> convert so Sunday=0..Saturday=6
    final leadingBlanks = firstDayGreg.weekday % 7;
    final totalCells = leadingBlanks + daysCount;
    final monthOccasions = HijriCalendarService.occasionsForMonth(_viewMonth);

    final whiteDay13Greg = HijriCalendarService.hijriToGregorian(_viewYear, _viewMonth, 13);
    final whiteDay15Greg = HijriCalendarService.hijriToGregorian(_viewYear, _viewMonth, 15);
    final isViewingCurrentMonth =
        _viewYear == _todayHijri.year && _viewMonth == _todayHijri.month;

    return AppScaffold(
      title: s.prayerHijriCalendarTitle,
      usePadding: false,
      actions: [
        if (!isViewingCurrentMonth)
          TextButton(
            onPressed: _jumpToToday,
            child: Text(
              s.prayerToday,
              style: TextStyle(fontWeight: FontWeight.w700, color: primary),
            ),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        children: [
          // Today Summary Banner
          AppFadeSlideIn(
            index: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    primary,
                    Color.lerp(primary, Colors.black, 0.24) ?? primary,
                  ],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.prayerHijriFullDate(
                            _todayHijri.day.localizedNumber(locale),
                            _todayHijri.monthName(strings: s),
                            _todayHijri.year.localizedNumber(locale),
                          ),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.prayerCorrespondingGregorian(
                            now.day.localizedNumber(locale),
                            gregMonths[now.month - 1],
                            now.year.localizedNumber(locale),
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Calendar Month Card
          AppFadeSlideIn(
            index: 1,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  // Month Navigation Header
                  Row(
                    children: [
                      IconButton(
                        tooltip: s.prayerPrevMonthTooltip,
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: () => _shiftMonth(-1),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              s.prayerHijriMonthYear(
                                viewMonthName,
                                _viewYear.localizedNumber(locale),
                              ),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: onBg,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatGregorianShort(firstDayGreg, s, locale)} — ${_formatGregorianShort(lastDayGreg, s, locale)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: onBg.withValues(alpha: 0.56),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: s.prayerNextMonthTooltip,
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: () => _shiftMonth(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Weekday Headers (Sunday=0 .. Friday=5 .. Saturday=6)
                  Row(
                    children: List.generate(weekdays.length, (i) {
                      return Expanded(
                        child: Text(
                          weekdays[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: i == 5 ? primary : onBg.withValues(alpha: 0.58),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  // Day Cells Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 4,
                      childAspectRatio: 0.92,
                    ),
                    itemCount: totalCells,
                    itemBuilder: (context, idx) {
                      if (idx < leadingBlanks) return const SizedBox.shrink();
                      final hDay = idx - leadingBlanks + 1;
                      final greg = firstDayGreg.add(Duration(days: hDay - 1));
                      final isToday = isViewingCurrentMonth && hDay == _todayHijri.day;
                      final isWhite = hDay == 13 || hDay == 14 || hDay == 15;
                      final occasion = HijriCalendarService.occasionOn(_viewMonth, hDay);

                      Color bg = Colors.transparent;
                      Border? cellBorder;
                      if (isToday) {
                        bg = primary;
                      } else if (isWhite) {
                        bg = secondary.withValues(alpha: isDark ? 0.22 : 0.14);
                        cellBorder = Border.all(
                          color: secondary.withValues(alpha: 0.55),
                          width: 1,
                        );
                      }

                      return Container(
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(10),
                          border: cellBorder,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              hDay.localizedNumber(locale),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight:
                                    (isToday || isWhite) ? FontWeight.w800 : FontWeight.w600,
                                color: isToday
                                    ? Colors.white
                                    : (isWhite ? secondary : onBg),
                              ),
                            ),
                            Text(
                              greg.day.localizedNumber(locale),
                              style: TextStyle(
                                fontSize: 9.5,
                                color: isToday
                                    ? Colors.white.withValues(alpha: 0.8)
                                    : onBg.withValues(alpha: 0.44),
                              ),
                            ),
                            if (occasion != null)
                              Container(
                                width: 4,
                                height: 4,
                                margin: const EdgeInsets.only(top: 1),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isToday ? Colors.white : primary,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  // Legend
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _legendDot(color: primary, label: s.prayerToday),
                      _legendDot(color: secondary, label: s.prayerWhiteDaysLegend),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // White Days Fasting Reminder Card
          AppFadeSlideIn(
            index: 2,
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: secondary.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: secondary.withValues(alpha: isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.brightness_3_rounded, color: secondary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.prayerWhiteDaysOfMonth(viewMonthName),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: onBg,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.prayerWhiteDaysRange(
                            _formatGregorianShort(whiteDay13Greg, s, locale),
                            _formatGregorianShort(whiteDay15Greg, s, locale),
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            color: onBg.withValues(alpha: 0.68),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => NavigatorHelper.pushNamed(AppRoutes.alarm),
                    child: Text(
                      s.prayerReminderBtn,
                      style: TextStyle(fontWeight: FontWeight.w700, color: primary),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (monthOccasions.isNotEmpty) ...[
            const SizedBox(height: 14),
            AppFadeSlideIn(
              index: 3,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.prayerOccasionsThisMonth,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...monthOccasions.map((o) {
                      final gregDate = HijriCalendarService.hijriToGregorian(
                        _viewYear,
                        o.hijriMonth,
                        o.hijriDay,
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                o.hijriDay.localizedNumber(locale),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    o.localizedTitle(s),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: onBg,
                                    ),
                                  ),
                                  Text(
                                    '${o.localizedSubtitle(s)} • ${_formatGregorianShort(gregDate, s, locale)}',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      color: onBg.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legendDot({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: context.themeColors.onBackground.withValues(alpha: 0.68),
          ),
        ),
      ],
    );
  }
}
