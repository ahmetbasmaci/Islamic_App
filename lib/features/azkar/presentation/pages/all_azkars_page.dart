import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/utils/app_router.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../azkar.dart';

class AllAzkarsPage extends StatefulWidget {
  const AllAzkarsPage({super.key});

  @override
  State<AllAzkarsPage> createState() => _AllAzkarsPageState();
}

class _AllAzkarsPageState extends State<AllAzkarsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return AppScaffold(
      title: s.muslimZikrs,
      usePadding: false,
      isRootTab: true,
      actions: [
        IconButton(
          tooltip: s.azkarSmartTasbihTitle,
          icon: const Icon(Icons.touch_app_rounded),
          onPressed: () => NavigatorHelper.pushNamed(AppRoutes.tasbih),
        ),
      ],
      body: BlocBuilder<AzkarCubit, AzkarState>(
        builder: (context, state) {
          final cubit = context.read<AzkarCubit>();
          final allItems = [
            ...cubit.getAllAzkarCategories(s),
            cubit.getAllahNamesCategories(s).first,
          ];
          final normalizedQuery = _query.trim().toLowerCase().removeTashkil;
          final filtered = normalizedQuery.isEmpty
              ? allItems
              : allItems
                  .where(
                    (item) => item
                        .localizedTitle(context)
                        .toLowerCase()
                        .removeTashkil
                        .contains(normalizedQuery),
                  )
                  .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  onChanged: (val) => setState(() => _query = val),
                  decoration: InputDecoration(
                    hintText: s.azkarSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setState(() => _query = ''),
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          s.azkarNoSearchResults,
                          style: context.theme.textTheme.bodyMedium,
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.25,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final model = filtered[index];
                          return AppFadeSlideIn(
                            index: index % 6,
                            child: _AzkarCategoryGridCard(model: model),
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

class _AzkarCategoryGridCard extends StatelessWidget {
  const _AzkarCategoryGridCard({required this.model});

  final ZikrCategoryModel model;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return AppPressableScale(
      borderRadius: BorderRadius.circular(16),
      onTap: () => NavigatorHelper.pushNamed(AppRoutes.azkar, extra: model),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: context.isDark ? 0.18 : 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: model.icon != null
                  ? Icon(model.icon, color: primary, size: 24)
                  : Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(model.imagePath, fit: BoxFit.contain),
                    ),
            ),
            const SizedBox(height: 10),
            Text(
              model.localizedTitle(context),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.3,
                color: context.themeColors.onBackground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
