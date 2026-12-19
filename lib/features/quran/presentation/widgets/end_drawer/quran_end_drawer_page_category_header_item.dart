import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../../quran.dart';

class QuranEndDrawerPageCategoryHeaderItem extends StatelessWidget {
  final String title;
  final Icon icon;
  final int index;
  final int count;

  const QuranEndDrawerPageCategoryHeaderItem({
    super.key,
    required this.title,
    required this.icon,
    required this.index,
    this.count = 0,
  });

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    return Expanded(
      child: BlocBuilder<QuranEndDrawerCubit, QuranEndDrawerState>(
        builder: (context, state) {
          final isSelected = state.currentPage == index;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              context.read<QuranEndDrawerCubit>().goToPage(index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
              decoration: BoxDecoration(
                color: isSelected ? primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon.icon,
                    size: 16,
                    color: isSelected ? Colors.white : onBg.withValues(alpha: 0.65),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      '$title (${count.arabicNumber})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : onBg.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
