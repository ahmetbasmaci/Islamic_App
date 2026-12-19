import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/enum_extentions.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import 'package:zad_almumin/features/favorite/presentation/cubit/favorite_cubit.dart';
import '../../../../core/utils/enums/enums.dart';

class FavoriteSelectZikrType extends StatelessWidget {
  const FavoriteSelectZikrType({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavoriteCubit, FavoriteState>(
      builder: (context, state) {
        return AppModernDropdown<FavoriteZikrCategory>(
          value: state.favoriteZikrCategory,
          leadingIcon: Icons.filter_list_rounded,
          menuTitle: 'تصفية المحفوظات',
          items: FavoriteZikrCategory.values
              .map(
                (e) => AppModernDropdownItem<FavoriteZikrCategory>(
                  value: e,
                  label: e.translatedName,
                ),
              )
              .toList(),
          onChanged: (newSelectedType) {
            context.read<FavoriteCubit>().changeFavoriteZikrCategory(newSelectedType);
          },
        );
      },
    );
  }
}
