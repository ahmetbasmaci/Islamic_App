import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import '../../../../../core/utils/resources/resources.dart';
import '../../../quran.dart';

class QuranPageTop extends StatelessWidget {
  const QuranPageTop({super.key});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.showTopFooterPart != curr.showTopFooterPart ||
          (curr.showTopFooterPart &&
              prev.selectedPageInfo != curr.selectedPageInfo),
      builder: (context, state) {
        final visible = state.showTopFooterPart;
        final pageInfo = state.selectedPageInfo;
        final cleanSurahName = pageInfo.surahName.removeTashkil.trim();
        final surahTitle = cleanSurahName.startsWith('سورة')
            ? cleanSurahName
            : 'سورة $cleanSurahName';
        final titleText = cleanSurahName.isNotEmpty
            ? '$surahTitle • ص ${pageInfo.pageNumber.arabicNumber}'
            : 'القرآن الكريم';

        return IgnorePointer(
          ignoring: !visible,
          child: AnimatedSlide(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            offset: visible ? Offset.zero : const Offset(0, -1.1),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: visible ? 1.0 : 0.0,
              child: Container(
                padding: EdgeInsets.only(top: topInset),
                decoration: AppDecorations.quranTopCard(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: kToolbarHeight,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            const QuranTopEndDrawerButton(),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                titleText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: context.themeColors.onBackground,
                                ),
                              ),
                            ),
                            const _QuranTopHifzToggleButton(),
                            const QuranTopSearchButton(),
                            const QuranTopMenuButton(),
                          ],
                        ),
                      ),
                    ),
                    MushafQiraahToolbar(currentPage: pageInfo.pageNumber),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuranTopHifzToggleButton extends StatelessWidget {
  const _QuranTopHifzToggleButton();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      buildWhen: (prev, curr) => prev.memorizationMode != curr.memorizationMode,
      builder: (context, state) {
        final primary = context.themeColors.primary;
        final active = state.isMemorizationActive;
        return IconButton(
          tooltip: switch (state.memorizationMode) {
            MemorizationMaskMode.off => 'تفعيل وضع التحفيظ (إخفاء الآيات)',
            MemorizationMaskMode.hideAyahs => 'التبديل لإخفاء كلمات متبادلة',
            MemorizationMaskMode.hideAlternateWords => 'إيقاف وضع التحفيظ',
          },
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: active
                ? BoxDecoration(
                    color: primary.withValues(alpha: context.isDark ? 0.25 : 0.14),
                    borderRadius: BorderRadius.circular(10),
                  )
                : null,
            child: Icon(
              active ? Icons.visibility_off_rounded : Icons.visibility_outlined,
              size: 21,
              color: active ? primary : context.themeColors.onBackground,
            ),
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            final cubit = context.read<MushafQiraatCubit>();
            cubit.cycleMemorizationMode();
            final next = cubit.state.memorizationMode;
            ToatsHelper.show(
              switch (next) {
                MemorizationMaskMode.hideAyahs =>
                  'وضع التحفيظ: إخفاء الآيات — اضغط على أي آية مخفية لكشفها',
                MemorizationMaskMode.hideAlternateWords =>
                  'وضع التحفيظ: إخفاء كلمات متبادلة — اضغط على الكلمة لكشفها',
                MemorizationMaskMode.off => 'تم إيقاف وضع التحفيظ وإظهار المصحف كاملاً',
              },
            );
          },
        );
      },
    );
  }
}
