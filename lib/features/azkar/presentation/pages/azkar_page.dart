import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/helpers/toats_helper.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/utils/resources/app_sizes.dart';
import '../../../../core/utils/resources/app_styles.dart';
import '../../../../core/widget/app_card_widgets/app_card_widgets.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../../core/widget/progress_indicator/app_circular_progress_indicator.dart';
import '../../azkar.dart';
import '../widgets/azkar_completion_celebration.dart';

class _AzkarItemEntry {
  _AzkarItemEntry({
    required this.id,
    required this.title,
    required this.content,
    required this.description,
    required this.initialCount,
    required this.sourceModel,
  }) : remainingCount = initialCount;

  final String id;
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
          final subZikr = (model.list[i]['zekr'] ?? '').toString();
          if (subZikr.trim().isEmpty) continue;
          final subTitle = i == 0 ? model.title : '${model.title} ${i + 1}';
          _activeEntries.add(
            _AzkarItemEntry(
              id: 'zikr_${seq++}',
              title: subTitle,
              content: subZikr,
              description: model.description,
              initialCount: baseCount,
              sourceModel: model,
            ),
          );
        }
      } else {
        _activeEntries.add(
          _AzkarItemEntry(
            id: 'zikr_${seq++}',
            title: model.title,
            content: model.content,
            description: model.description,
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
      duration: const Duration(milliseconds: 360),
    );

    if (_activeEntries.isEmpty) {
      Future.delayed(const Duration(milliseconds: 320), () {
        if (mounted) {
          setState(() => _completedAll = true);
        }
      });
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
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: _buildZikrCardBody(context, entry, isRemoving: isRemoving),
        ),
      ),
    );
  }

  Widget _buildZikrCardBody(
    BuildContext context,
    _AzkarItemEntry entry, {
    bool isRemoving = false,
  }) {
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final isDone = entry.remainingCount <= 0;
    final accent = isDone ? success : primary;

    return AppCardWithTappingAnimation(
      canTap: !isDone && !isRemoving,
      useMargin: true,
      onTap: () {},
      onTapUp: () => _onTapZikrCard(entry),
      child: AppCardContent(
        topPartWidget: AppCardTopPart(
          centerWidget: Text(
            entry.title,
            textAlign: TextAlign.center,
            style: AppStyles.titleMedium(context).copyWith(color: primary),
          ),
        ),
        centerPartWidget: AppCardCenterPartWidget(
          content: entry.content,
          description: entry.description,
        ),
        footerPartWidget: Padding(
          padding: EdgeInsets.only(top: AppSizes.cardPadding * 2),
          child: Column(
            children: [
              AppCardContentFooterPartButtons(
                content: entry.content,
                item: entry.sourceModel,
              ),
              const SizedBox(height: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: context.isDark ? 0.22 : 0.11),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.4),
                ),
                child: isDone
                    ? Icon(Icons.check_rounded, color: accent, size: 26)
                    : Text(
                        '${entry.remainingCount}',
                        style: AppStyles.titleMedium(context).copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeader(BuildContext context) {
    final completed = (_totalCount - _activeEntries.length).clamp(0, _totalCount);
    final progress = _totalCount > 0 ? completed / _totalCount : 0.0;
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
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
              Icon(Icons.spa_outlined, size: 17, color: primary),
              const SizedBox(width: 8),
              Text(
                'المتبقي ${_activeEntries.length} من $_totalCount',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.themeColors.onBackground,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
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
                minHeight: 6,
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

    return AppScaffold(
      title: widget.zikrCategoryModel.title,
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
              categoryTitle: widget.zikrCategoryModel.title,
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
                  padding: const EdgeInsets.only(top: 6, bottom: 28),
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
