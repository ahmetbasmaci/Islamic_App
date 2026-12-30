import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';

import '../../../domain/entities/qiraah_riwayah.dart';
import '../../cubit/audio/quran_audio_btn_cubit.dart';
import '../../cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import '../../cubit/quran/quran_cubit.dart';
import '../../cubit/quran_reader/quran_reader_cubit.dart';
import 'mushaf_tajweed_legend_sheet.dart';

/// UI/UX Pro Max redesign:
/// - Minimalist Swiss-clean RTL layout with 8dp rhythm & >=48dp touch targets
/// - Live Visual Pair Hero Card with one-tap Swap (⇄)
/// - 2 calm segmented views: Riwayat & Comparison | Mushaf Paper Themes
/// - Native KFGQPC sample word inside every Riwayah card
/// - Progressive disclosure: Qira'at system explainer lives inside the ⓘ info modal
class MushafRiwayahPickerSheet extends StatefulWidget {
  const MushafRiwayahPickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    final mushafQiraatCubit = context.read<MushafQiraatCubit>();
    final readerCubit = context.read<QuranReaderCubit>();
    final audioCubit = context.read<QuranAudioButtonCubit>();
    final quranCubit = context.read<QuranCubit>();

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: mushafQiraatCubit),
          BlocProvider.value(value: readerCubit),
          BlocProvider.value(value: audioCubit),
          BlocProvider.value(value: quranCubit),
        ],
        child: const MushafRiwayahPickerSheet(),
      ),
    );
  }

  @override
  State<MushafRiwayahPickerSheet> createState() => _MushafRiwayahPickerSheetState();
}

class _MushafRiwayahPickerSheetState extends State<MushafRiwayahPickerSheet> {
  int _activeTab = 0; // 0 = Riwayat & Comparison, 1 = Paper Themes

  static String _sampleWordFor(QiraahRiwayah riwayah) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return 'مَٰلِكِ';
      case QiraahRiwayah.shubahAsim:
        return 'هُزُؤٗا';
      case QiraahRiwayah.warshNafi:
        return 'يُومِنُونَ';
      case QiraahRiwayah.qalunNafi:
        return 'مَلِكِ';
    }
  }

  void _showSystemInfoModal(BuildContext context) {
    final s = AppStrings.of(context);
    final primary = context.theme.colorScheme.primary;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.school_outlined, color: primary, size: 26),
        ),
        title: Text(
          s.riwayahSystemInfoTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        content: Text(
          s.riwayahSystemInfoBody,
          style: const TextStyle(fontSize: 13.5, height: 1.65),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              Navigator.of(context).pop();
              final surah = context.read<QuranCubit>().state.selectedPageInfo.surahNumber;
              NavigatorHelper.pushNamed(
                AppRoutes.qiraatGuide,
                extra: {'surahNumber': surah > 0 ? surah : 2, 'tabIndex': 0},
              );
            },
            child: Text(s.quranQiraatGuideChip),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(s.done),
          ),
        ],
      ),
    );
  }

  void _selectPrimary(BuildContext context, QiraahRiwayah r) {
    HapticFeedback.selectionClick();
    context.read<MushafQiraatCubit>().selectRiwayah(r);
    context.read<QuranReaderCubit>().syncForRiwayah(r);
    context.read<QuranAudioButtonCubit>().stop();
  }

  void _swapPair(BuildContext context, MushafQiraatState state) {
    HapticFeedback.mediumImpact();
    context
        .read<MushafQiraatCubit>()
        .selectRiwayahPair(state.compareRiwayah, state.activeRiwayah);
    context.read<QuranReaderCubit>().syncForRiwayah(state.compareRiwayah);
    context.read<QuranAudioButtonCubit>().stop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = context.theme.colorScheme;
    final isDark = context.isDark;
    final primary = scheme.primary;
    final diffAccent = isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    final sheetBg = AppThemes.cardSurface(context.theme.brightness);
    final hairline = AppThemes.hairlineBorder(context.theme.brightness);

    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      builder: (context, state) {
        return Container(
          constraints: BoxConstraints(maxHeight: context.height * 0.88),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                // Clean Header with Info button (progressive disclosure)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
                    children: [
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          s.riwayahPickerTitle,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        tooltip: s.riwayahSystemInfoTitle,
                        icon: Icon(Icons.info_outline_rounded, color: primary),
                        onPressed: () => _showSystemInfoModal(context),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                // Live Visual Pair Hero Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _PairHeroCard(
                    state: state,
                    primary: primary,
                    diffAccent: diffAccent,
                    hairline: hairline,
                    isDark: isDark,
                    onSwap: () => _swapPair(context, state),
                  ),
                ),
                const SizedBox(height: 12),
                // Clean 2-Segment Switcher
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _segmentTab(
                          label: s.riwayahPickerTabRiwayat,
                          icon: Icons.compare_arrows_rounded,
                          selected: _activeTab == 0,
                          primary: primary,
                          sheetBg: sheetBg,
                          onTap: () => setState(() => _activeTab = 0),
                        ),
                        _segmentTab(
                          label: s.riwayahPickerTabPaper,
                          icon: Icons.palette_outlined,
                          selected: _activeTab == 1,
                          primary: primary,
                          sheetBg: sheetBg,
                          onTap: () => setState(() => _activeTab = 1),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _activeTab == 0
                          ? _buildRiwayatView(
                              context: context,
                              state: state,
                              primary: primary,
                              diffAccent: diffAccent,
                              hairline: hairline,
                              isDark: isDark,
                              s: s,
                            )
                          : _buildPaperThemeView(
                              context: context,
                              state: state,
                              primary: primary,
                              s: s,
                            ),
                    ),
                  ),
                ),
                // Clean Bottom Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: hairline)),
                  ),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          final surah =
                              context.read<QuranCubit>().state.selectedPageInfo.surahNumber;
                          NavigatorHelper.pushNamed(
                            AppRoutes.qiraatGuide,
                            extra: {'surahNumber': surah > 0 ? surah : 2, 'tabIndex': 0},
                          );
                        },
                        icon: const Icon(Icons.menu_book_outlined, size: 18),
                        label: Text(s.quranQiraatGuideChip),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          s.done,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _segmentTab({
    required String label,
    required IconData icon,
    required bool selected,
    required Color primary,
    required Color sheetBg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: selected ? sheetBg : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        elevation: selected ? 1 : 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: selected ? primary : context.theme.colorScheme.onSurface.withValues(alpha: 0.62),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.8,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected
                          ? primary
                          : context.theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRiwayatView({
    required BuildContext context,
    required MushafQiraatState state,
    required Color primary,
    required Color diffAccent,
    required Color hairline,
    required bool isDark,
    required AppStrings s,
  }) {
    final cubit = context.read<MushafQiraatCubit>();
    return Column(
      key: const ValueKey('tab_riwayat'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeading(s.riwayahPickerActiveLabel, primary),
        const SizedBox(height: 8),
        _imamSectionLabel(s.quranImamAsim, s.quranKufiCounting),
        const SizedBox(height: 6),
        Row(
          children: RiwayahCatalog.forImam(QiraahImam.asim).map((p) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _RiwayahCard(
                  profile: p,
                  sampleWord: _sampleWordFor(p.riwayah),
                  selected: state.activeRiwayah == p.riwayah,
                  accent: primary,
                  hairline: hairline,
                  isDark: isDark,
                  onTap: () => _selectPrimary(context, p.riwayah),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _imamSectionLabel(s.qiraatImamNafi, s.quranMadaniCounting),
        const SizedBox(height: 6),
        Row(
          children: RiwayahCatalog.forImam(QiraahImam.nafi).map((p) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _RiwayahCard(
                  profile: p,
                  sampleWord: _sampleWordFor(p.riwayah),
                  selected: state.activeRiwayah == p.riwayah,
                  accent: primary,
                  hairline: hairline,
                  isDark: isDark,
                  onTap: () => _selectPrimary(context, p.riwayah),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        _sectionHeading(s.riwayahPickerCompareLabel, diffAccent),
        const SizedBox(height: 8),
        Row(
          children: RiwayahCatalog.all
              .where((p) => p.riwayah != state.activeRiwayah)
              .map((p) {
            final selected = p.riwayah == state.compareRiwayah;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    cubit.selectCompareRiwayah(p.riwayah);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? diffAccent.withValues(alpha: isDark ? 0.24 : 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? diffAccent : hairline,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          p.localizedShortLabel(s),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? diffAccent
                                : context.theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          RiwayahCatalog.isSameImamPair(state.activeRiwayah, p.riwayah)
                              ? s.riwayahPairSameImamBadge
                              : s.riwayahPairCrossImamBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            color: context.theme.colorScheme.onSurface.withValues(alpha: 0.62),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: hairline),
          ),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            title: Text(
              s.riwayahHighlightDiffsToggle,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            value: state.showDiffsWithCounterpart,
            activeThumbColor: diffAccent,
            onChanged: (_) => cubit.toggleShowDiffs(),
          ),
        ),
      ],
    );
  }

  Widget _buildPaperThemeView({
    required BuildContext context,
    required MushafQiraatState state,
    required Color primary,
    required AppStrings s,
  }) {
    final cubit = context.read<MushafQiraatCubit>();
    return Column(
      key: const ValueKey('tab_paper'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeading(s.paperThemePickerTitle, primary),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.38,
          children: MushafPaperTheme.values.map((theme) {
            final selected = state.paperTheme == theme;
            final bg = theme.swatchPreviewColor();
            final isThemeDark = theme == MushafPaperTheme.amoledNight;
            final ink = isThemeDark ? const Color(0xFFF4F0E4) : const Color(0xFF080808);
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.selectionClick();
                cubit.selectPaperTheme(theme);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? primary : Colors.grey.withValues(alpha: 0.35),
                    width: selected ? 2.2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: selected ? primary : ink.withValues(alpha: 0.35),
                      ),
                    ),
                    Text(
                      'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                      textDirection: TextDirection.rtl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: RiwayahCatalog.hafsFontFamily,
                        fontSize: 16,
                        color: ink,
                      ),
                    ),
                    Text(
                      theme.localizedLabel(s),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: ink.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: context.isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppThemes.hairlineBorder(context.theme.brightness),
            ),
          ),
          child: SwitchListTile(
            value: state.largeTextMode,
            onChanged: (_) {
              HapticFeedback.selectionClick();
              cubit.toggleLargeTextMode();
            },
            secondary: Icon(Icons.format_size_rounded, color: primary),
            title: Text(
              s.mushafLargeTextModeTitle,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              s.mushafLargeTextModeSubtitle,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: context.isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppThemes.hairlineBorder(context.theme.brightness),
            ),
          ),
          child: Column(
            children: [
              SwitchListTile(
                value: state.showTajweedColors,
                onChanged: (_) {
                  HapticFeedback.selectionClick();
                  cubit.toggleShowTajweedColors();
                },
                secondary: Icon(Icons.palette_outlined, color: primary),
                title: Text(
                  s.tajweedColorsToggleTitle,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  s.tajweedColorsToggleSubtitle,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: TextButton.icon(
                    onPressed: () => MushafTajweedLegendSheet.show(context),
                    icon: const Icon(Icons.info_outline_rounded, size: 16),
                    label: Text(s.tajweedLegendTitle),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeading(String text, Color color) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Text(
        text,
        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }

  Widget _imamSectionLabel(String name, String counting) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Row(
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              counting,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: context.theme.colorScheme.onSurface.withValues(alpha: 0.58),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PairHeroCard extends StatelessWidget {
  const _PairHeroCard({
    required this.state,
    required this.primary,
    required this.diffAccent,
    required this.hairline,
    required this.isDark,
    required this.onSwap,
  });

  final MushafQiraatState state;
  final Color primary;
  final Color diffAccent;
  final Color hairline;
  final bool isDark;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final active = state.activeProfile;
    final compare = state.counterpartProfile;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: isDark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  s.quranCurrentRiwayahBadge,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  active.localizedShortLabel(s),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: context.theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  active.localizedImam(s),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: context.theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
          Tooltip(
            message: s.riwayahSwapTooltip,
            child: Material(
              color: primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onSwap,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.swap_horiz_rounded, color: Colors.white, size: 22),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  state.isSameImamComparison
                      ? s.riwayahPairSameImamBadge
                      : s.riwayahPairCrossImamBadge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: diffAccent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  compare.localizedShortLabel(s),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: diffAccent,
                  ),
                ),
                Text(
                  compare.localizedImam(s),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: context.theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RiwayahCard extends StatelessWidget {
  const _RiwayahCard({
    required this.profile,
    required this.sampleWord,
    required this.selected,
    required this.accent,
    required this.hairline,
    required this.isDark,
    required this.onTap,
  });

  final RiwayahProfile profile;
  final String sampleWord;
  final bool selected;
  final Color accent;
  final Color hairline;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: isDark ? 0.24 : 0.10)
              : (isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : hairline,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    profile.localizedShortLabel(s),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: selected ? accent : context.theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: selected ? accent : hairline,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              sampleWord,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: profile.fontFamily,
                fontSize: 20,
                height: 1.25,
                color: context.theme.colorScheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
