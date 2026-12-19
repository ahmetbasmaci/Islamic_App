import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../config/local/l10n.dart';
import '../../../../../core/widget/app_card_widgets/app_card_widgets.dart';
import '../../../home.dart';

class AppCardContentQuran extends StatefulWidget {
  const AppCardContentQuran({super.key});

  @override
  State<AppCardContentQuran> createState() => _AppCardContentQuranState();
}

class _AppCardContentQuranState extends State<AppCardContentQuran> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<HomeQuranCardCubit>();
    if (cubit.state is! HomeQuranCardLoadedState) {
      cubit.getRandomAyah();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCardWithTitle(
      outsideTitle: AppStrings.of(context).quranBigTitle,
      child: BlocBuilder<HomeQuranCardCubit, HomeQuranCardState>(
        builder: (context, state) {
          if (state is HomeQuranCardLoadedState) {
            return QuranCardWidget(
              quranCardModel: state.quranCardModel,
              onReferesh: () => context.read<HomeQuranCardCubit>().getRandomAyah(),
            );
          }
          if (state is HomeQuranCardErrorState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => context.read<HomeQuranCardCubit>().getRandomAyah(),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          );
        },
      ),
    );
  }
}
