import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/core/widget/drawer/app_drawer.dart';
import '../../quran.dart';

class QuranPage extends StatefulWidget {
  const QuranPage({super.key, this.showInKahf = false});
  final bool showInKahf;
  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> with TickerProviderStateMixin {
  late final QuranCubit _quranCubit;

  @override
  void initState() {
    super.initState();
    _quranCubit = context.read<QuranCubit>();
    _quranCubit.initPage(this, widget.showInKahf);
    try {
      WakelockPlus.enable();
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      WakelockPlus.disable();
    } catch (_) {}
    _quranCubit.disposePage();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      builder: (context, state) {
        return Scaffold(
          resizeToAvoidBottomInset: false,
          key: AppConstants.scaffoldKey,
          drawer: const AppDrawer(),
          endDrawer: const QuranEndDrawer(),
          body: SizedBox(
            height: context.height,
            width: context.width,
            child: const Stack(
              children: [
                QuranPageBody(),
                QuranPageTop(),
                QuranPageFooter(),
              ],
            ),
          ),
        );
      },
    );
  }
}
