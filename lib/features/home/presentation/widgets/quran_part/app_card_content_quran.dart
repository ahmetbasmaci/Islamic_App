import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/widget/animations/card_flip_3d.dart';
import '../../../home.dart';

class AppCardContentQuran extends StatefulWidget {
  const AppCardContentQuran({super.key});

  @override
  State<AppCardContentQuran> createState() => _AppCardContentQuranState();
}

class _AppCardContentQuranState extends State<AppCardContentQuran> {
  final GlobalKey<CardFlip3DState> _flipKey = GlobalKey<CardFlip3DState>();
  QuranCardModel? _lastLoaded;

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
    return BlocConsumer<HomeQuranCardCubit, HomeQuranCardState>(
      listener: (context, state) {
        if (state is HomeQuranCardLoadedState) {
          _lastLoaded = state.quranCardModel;
        }
      },
      builder: (context, state) {
        final model = state is HomeQuranCardLoadedState ? state.quranCardModel : _lastLoaded;
        if (model != null) {
          return CardFlip3D(
            key: _flipKey,
            child: QuranCardWidget(
              quranCardModel: model,
              onReferesh: () {
                final cubit = context.read<HomeQuranCardCubit>();
                _flipKey.currentState?.triggerFlip(
                  onMidpoint: () => cubit.getRandomAyah(),
                );
              },
            ),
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
                  child: Text(AppStrings.of(context).appRetry),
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
    );
  }
}
