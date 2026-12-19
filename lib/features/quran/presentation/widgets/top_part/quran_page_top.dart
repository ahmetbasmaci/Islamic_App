import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../../../../core/utils/resources/resources.dart';
import '../../../quran.dart';

class QuranPageTop extends StatelessWidget {
  const QuranPageTop({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      builder: (context, state) {
        final visible = state.showTopFooterPart;
        return SafeArea(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: visible ? (kToolbarHeight + 48) : 0,
            width: context.width,
            decoration: AppDecorations.quranTopCard(context),
            clipBehavior: Clip.hardEdge,
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: kToolbarHeight,
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
                          icon: AppIcons.drawer,
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                        const QuranTopHomeButton(),
                        const QuranTopMenuButton(),
                        const Spacer(),
                        const QuranTopSearchButton(),
                        const QuranTopEndDrawerButton(),
                      ],
                    ),
                  ),
                  MushafQiraahToolbar(currentPage: state.selectedPageInfo.pageNumber),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
