import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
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
    return Scaffold(
      resizeToAvoidBottomInset: false,
      key: AppConstants.scaffoldKey,
      endDrawer: const QuranEndDrawer(),
      body: const Stack(
        children: [
          Positioned.fill(child: QuranPageBody()),
          Positioned(top: 0, left: 0, right: 0, child: QuranPageTop()),
          Positioned(bottom: 0, left: 0, right: 0, child: QuranPageFooter()),
        ],
      ),
    );
  }
}
