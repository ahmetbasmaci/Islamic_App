import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/helpers/toats_helper.dart';
import '../../../../core/services/app_review_service.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../../core/widget/buttons/copy_button.dart';
import '../../../../core/widget/buttons/share_button.dart';
import '../../../../core/widget/progress_indicator/app_circular_progress_indicator.dart';
import '../../../../core/widget/share_card/share_card_models.dart';
import '../../../../core/widget/share_card/share_card_sheet.dart';
import '../../../../src/injection_container.dart';
import '../../../favorite_button/presentation/widgets/favorite_button.dart';
import '../../azkar.dart';
import '../widgets/azkar_completion_celebration.dart';

class _AzkarItemEntry {
  _AzkarItemEntry({
    required this.id,
    required this.orderNumber,
    required this.title,
    required this.content,
    required this.description,
    required this.initialCount,
    required this.sourceModel,
  }) : remainingCount = initialCount;

  final String id;
  final int orderNumber;
  final String title;
  final String content;
  final String description;
  final int initialCount;
  int remainingCount;
  final ZikrCardModel sourceModel;
}

class AzkarPage extends StatefulWidget {
  const AzkarPage({super.key, required this.zikrCategoryModel});

  final ZikrCategoryModel zikrCategoryModel;

  @override
  State<AzkarPage> createState() => _AzkarPageState();
}

class _AzkarPageState extends State<AzkarPage> {
  final GlobalKey<AnimatedListState> _animatedListKey = GlobalKey<AnimatedListState>();
  final List<_AzkarItemEntry> _activeEntries = [];
  int _totalCount = 0;
  bool _entriesInitialized = false;
  bool _completedAll = false;

  @override
  void initState() {
    super.initState();
    context.read<AzkarCubit>().readData(widget.zikrCategoryModel.category);
  }

  void _initializeEntriesIfNeeded(List<ZikrCardModel> models) {
    if (_entriesInitialized || models.isEmpty) return;
    _entriesInitialized = true;
    int seq = 0;
    for (final model in models) {
      final baseCount = model.count > 0 ? model.count : 1;
      if (model.haveList && model.list.isNotEmpty) {
        for (int i = 0; i < model.list.length; i++) {
          final itemMap = model.list[i];
          final subZikr = ((itemMap['content'] ?? itemMap['zekr']) ?? '').toString().trim();
          if (subZikr.isEmpty) continue;
          final subCount = int.tryParse((itemMap['count'] ?? '').toString()) ?? baseCount;
          final subDesc = (itemMap['description'] ?? '').toString().trim();
          final subTitle = i == 0 ? model.title : '${model.title} (${(i + 1).arabicNumber})';
          seq++;
          _activeEntries.add(
            _AzkarItemEntry(
              id: 'zikr_$seq',
              orderNumber: seq,
              title: subTitle,
              content: subZikr,
              description: subDesc.isNotEmpty ? subDesc : model.description,
              initialCount: subCount > 0 ? subCount : 1,
              sourceModel: model,
            ),
          );
        }
      } else if (model.content.trim().isNotEmpty) {
        seq++;
        _activeEntries.add(
          _AzkarItemEntry(
            id: 'zikr_$seq',
            orderNumber: seq,
            title: model.title,
            content: model.content.trim(),
            description: model.description.trim(),
            initialCount: baseCount,
            sourceModel: model,
          ),
        );
      }
    }
    _totalCount = _activeEntries.length;
  }

  void _onTapZikrCard(_AzkarItemEntry entry) {
    final index = _activeEntries.indexWhere((e) => e.id == entry.id);
    if (index == -1 || entry.remainingCount <= 0) return;

    setState(() {
      entry.remainingCount--;
    });

    if (entry.remainingCount > 0) {
      HapticFeedback.lightImpact();
      return;
    }

    HapticFeedback.mediumImpact();
    final removed = _activeEntries.removeAt(index);
    _animatedListKey.currentState?.removeItem(
      index,
      (context, animation) => _buildAnimatedCard(
        context: context,
        entry: removed,
        animation: animation,
        isRemoving: true,
      ),
      duration: const Duration(milliseconds: 340),
    );

    _showUndoSnackBar(removed, index);

    if (_activeEntries.isEmpty) {
      unawaited(
        GetItManager.instance.appReviewService
            .recordMilestone(ReviewMilestone.azkarCategoryCompleted),
      );
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && _activeEntries.isEmpty) {
          setState(() => _completedAll = true);
        }
      });
    }
  }

  void _showUndoSnackBar(_AzkarItemEntry removed, int originalIndex) {
    final s = AppStrings.of(context);
    final label = removed.title.trim().isNotEmpty
        ? removed.title.trim()
        : s.azkarItemDefaultTitle(
            removed.orderNumber.localizedNumber(context.localeCode),
          );
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        content: Text(
          s.azkarItemCompletedSnackbar(label),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        action: SnackBarAction(
          label: s.azkarUndoButton,
          onPressed: () => _undoRemove(removed, originalIndex),
        ),
      ),
    );
  }

  void _undoRemove(_AzkarItemEntry entry, int originalIndex) {
    if (!mounted) return;
    entry.remainingCount = 1;
    final wasCompleted = _completedAll;
    final insertAt = originalIndex.clamp(0, _activeEntries.length);
    setState(() {
      _completedAll = false;
      _activeEntries.insert(insertAt, entry);
    });
    if (!wasCompleted) {
      _animatedListKey.currentState?.insertItem(
        insertAt,
        duration: const Duration(milliseconds: 280),
      );
    }
  }

  Widget _buildAnimatedCard({
    required BuildContext context,
    required _AzkarItemEntry entry,
    required Animation<double> animation,
    bool isRemoving = false,
  }) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SizeTransition(
      sizeFactor: curved,
      axisAlignment: -1.0,
      child: FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
          child: _ModernZikrCard(
            entry: entry,
            isRemoving: isRemoving,
            onTap: () => _onTapZikrCard(entry),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeader(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final completed = (_totalCount - _activeEntries.length).clamp(0, _totalCount);
    final progress = _totalCount > 0 ? completed / _totalCount : 0.0;
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.spa_rounded, size: 17, color: primary),
              const SizedBox(width: 8),
              Text(
                s.azkarRemainingProgress(
                  _activeEntries.length.localizedNumber(locale),
                  _totalCount.localizedNumber(locale),
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.themeColors.onBackground,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round().localizedNumber(locale)}%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(begin: 0, end: progress),
              builder: (context, val, _) => LinearProgressIndicator(
                value: val,
                minHeight: 5.5,
                backgroundColor: border,
                valueColor: AlwaysStoppedAnimation<Color>(primary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAllahNames = widget.zikrCategoryModel.category == ZikrCategories.allahNames;
    final categoryTitle = widget.zikrCategoryModel.localizedTitle(context);

    return AppScaffold(
      title: categoryTitle,
      usePadding: false,
      body: BlocConsumer<AzkarCubit, AzkarState>(
        listener: (context, state) {
          if (state is AzkarpageFieldState) {
            ToatsHelper.show(state.message);
          }
        },
        builder: (context, state) {
          if (state is AzkarpageLoadingState) {
            return const Center(child: AppCircularProgressIndicator());
          }

          if (isAllahNames) {
            final allahNamesDataList =
                state is AzkarpageLoadedState ? state.allahNamesDataList : <AllahNamesCardModel>[];
            return AnimationLimiter(
              child: ListView.builder(
                controller: context.read<AzkarCubit>().scrollController,
                padding: const EdgeInsets.only(top: 10, bottom: 28),
                itemCount: allahNamesDataList.length,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                itemBuilder: (context, index) => ZikrCardWidget.allahNames(
                  allahNamesCardModel: allahNamesDataList[index],
                ),
              ),
            );
          }

          final zikrDataList =
              state is AzkarpageLoadedState ? state.zikrDataList : <ZikrCardModel>[];
          _initializeEntriesIfNeeded(zikrDataList);

          if (!_entriesInitialized) {
            return const Center(child: AppCircularProgressIndicator());
          }

          if (_completedAll) {
            return AzkarCompletionCelebration(
              categoryTitle: categoryTitle,
              onFinish: () => NavigatorHelper.pop(context),
            );
          }

          return Column(
            children: [
              if (_totalCount > 0) _buildProgressHeader(context),
              Expanded(
                child: AnimatedList(
                  key: _animatedListKey,
                  controller: context.read<AzkarCubit>().scrollController,
                  padding: const EdgeInsets.fromLTRB(0, 4, 0, 28),
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  initialItemCount: _activeEntries.length,
                  itemBuilder: (context, index, animation) {
                    if (index >= _activeEntries.length) return const SizedBox.shrink();
                    return _buildAnimatedCard(
                      context: context,
                      entry: _activeEntries[index],
                      animation: animation,
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ModernZikrCard extends StatelessWidget {
  const _ModernZikrCard({
    required this.entry,
    required this.isRemoving,
    required this.onTap,
  });

  final _AzkarItemEntry entry;
  final bool isRemoving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final success = context.themeColors.success;
    final onBg = context.themeColors.onBackground;

    final isDone = entry.remainingCount <= 0;
    final accent = isDone ? success : primary;
    final completed = (entry.initialCount - entry.remainingCount).clamp(0, entry.initialCount);
    final progress = entry.initialCount > 0 ? completed / entry.initialCount : 1.0;

    final cleanTitle = entry.title.trim();
    final cleanDesc = entry.description.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Semantics(
        button: !isDone && !isRemoving,
        label: s.a11yZikrCardLabel(
          entry.remainingCount.localizedNumber(locale),
        ),
        child: AppPressableScale(
          borderRadius: BorderRadius.circular(20),
          onTap: (!isDone && !isRemoving) ? onTap : null,
        child: Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDone
                  ? success.withValues(alpha: 0.45)
                  : (completed > 0 ? primary.withValues(alpha: 0.34) : border),
              width: completed > 0 ? 1.25 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Compact Top Bar: Title badge on right + Radial Progress Counter Ring on top-left
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: isDark ? 0.18 : 0.09),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                cleanTitle.isNotEmpty
                                    ? cleanTitle
                                    : s.azkarItemDefaultTitle(
                                        entry.orderNumber.localizedNumber(locale),
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                            if (entry.initialCount > 1)
                              Text(
                                '${completed.localizedNumber(locale)} / ${entry.initialCount.localizedNumber(locale)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: onBg.withValues(alpha: 0.52),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Radial progress counter badge tucked neatly in the top corner
                      _ZikrRadialCounter(
                        remaining: entry.remainingCount,
                        progress: progress,
                        accent: accent,
                        trackColor: border,
                        isDone: isDone,
                      ),
                    ],
                  ),
                ),

                // Main Zikr Body (tight, readable, zero wasted voids)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Text(
                    entry.content,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.85,
                      fontWeight: FontWeight.w500,
                      color: onBg.withValues(alpha: 0.94),
                    ),
                  ),
                ),

                // Optional Fadl / Hadith Benefit Pill (only shown when non-empty)
                if (cleanDesc.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: secondary.withValues(alpha: isDark ? 0.14 : 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: secondary,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              cleanDesc,
                              style: TextStyle(
                                fontSize: 12.2,
                                height: 1.55,
                                color: onBg.withValues(alpha: 0.74),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Slim Action & Tap Hint Row
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 4, 14, 6),
                  decoration: BoxDecoration(
                    color: onBg.withValues(alpha: isDark ? 0.03 : 0.02),
                    border: Border(top: BorderSide(color: border.withValues(alpha: 0.65))),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isDone ? Icons.check_circle_rounded : Icons.touch_app_rounded,
                        size: 15,
                        color: accent.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isDone
                              ? s.azkarAcceptedLabel
                              : (entry.initialCount == 1
                                  ? s.azkarTapToComplete
                                  : s.azkarTapToCountRemaining(
                                      entry.remainingCount.localizedNumber(locale),
                                    )),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.8,
                            fontWeight: FontWeight.w600,
                            color: accent.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CopyButton(content: entry.content),
                          IconButton(
                            tooltip: AppStrings.of(context).shareCardSheetTitle,
                            icon: Icon(Icons.image_outlined, size: 20, color: accent),
                            onPressed: () {
                              final s = AppStrings.of(context);
                              ShareCardSheet.show(
                                context,
                                ShareCardPayload(
                                  type: ShareCardType.zikr,
                                  mainText: entry.content,
                                  secondaryText: entry.description.isNotEmpty
                                      ? entry.description
                                      : null,
                                  sourceLabel: entry.title.isNotEmpty
                                      ? entry.title
                                      : entry.sourceModel.title,
                                  badgeLabel: s.shareCardTypeZikr,
                                  plainTextFallback: entry.content,
                                ),
                              );
                            },
                          ),
                          ShareButton(content: entry.content),
                          FavoriteButton(item: entry.sourceModel),
                        ],
                      ),
                    ],
                  ),
                ),

                // Living Flush Bottom Progress Strip
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(begin: 0, end: progress),
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 3.5,
                    backgroundColor: border.withValues(alpha: 0.45),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _ZikrRadialCounter extends StatelessWidget {
  const _ZikrRadialCounter({
    required this.remaining,
    required this.progress,
    required this.accent,
    required this.trackColor,
    required this.isDone,
  });

  final int remaining;
  final double progress;
  final Color accent;
  final Color trackColor;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            tween: Tween<double>(begin: 0, end: progress),
            builder: (context, val, _) => SizedBox(
              width: 46,
              height: 46,
              child: CircularProgressIndicator(
                value: val,
                strokeWidth: 3.4,
                strokeCap: StrokeCap.round,
                backgroundColor: trackColor,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: context.isDark ? 0.2 : 0.1),
              shape: BoxShape.circle,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim,
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: isDone
                  ? Icon(
                      Icons.check_rounded,
                      key: const ValueKey('done'),
                      color: accent,
                      size: 20,
                    )
                  : Text(
                      remaining.localizedNumber(context.localeCode),
                      key: ValueKey<int>(remaining),
                      style: TextStyle(
                        fontSize: remaining >= 100 ? 12 : 15,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
