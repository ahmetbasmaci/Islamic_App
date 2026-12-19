import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/widget/animations/card_flip_3d.dart';
import 'package:zad_almumin/features/home/home.dart';
import 'package:zad_almumin/features/home/presentation/widgets/hadith_part/hadith_card_widget.dart';
import '../../../../../core/helpers/toats_helper.dart';
import '../../../../../src/injection_container.dart';

class AppCardContentHadith extends StatefulWidget {
  const AppCardContentHadith({super.key});

  @override
  State<AppCardContentHadith> createState() => _AppCardContentHadithState();
}

class _AppCardContentHadithState extends State<AppCardContentHadith> {
  final GlobalKey<CardFlip3DState> _flipKey = GlobalKey<CardFlip3DState>();
  HadithCardModel? _lastLoaded;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => GetItManager.instance.homeHadithCardCubit..getRandomHadith(),
      child: BlocConsumer<HomeHadithCardCubit, HomeHadithCardState>(
        listener: (context, state) {
          if (state is HomeHadithCardFieldState) {
            ToatsHelper.showError(state.message);
          } else if (state is HomeHadithCardLoadedState) {
            _lastLoaded = state.hadithCardModel;
          }
        },
        builder: (context, state) {
          final model = state is HomeHadithCardLoadedState ? state.hadithCardModel : _lastLoaded;
          if (model == null) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
            );
          }

          return CardFlip3D(
            key: _flipKey,
            child: HadithCardWidget(
              hadithCardModel: model,
              onReferesh: () {
                final cubit = context.read<HomeHadithCardCubit>();
                _flipKey.currentState?.triggerFlip(
                  onMidpoint: () => cubit.getRandomHadith(),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
