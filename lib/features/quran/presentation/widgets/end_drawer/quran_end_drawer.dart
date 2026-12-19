import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import 'package:zad_almumin/features/shell/presentation/pages/main_shell_page.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../quran.dart';

class QuranEndDrawer extends StatelessWidget {
  const QuranEndDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return BlocProvider(
      create: (context) => GetItManager.instance.quranEndDrawerCubit,
      child: BlocBuilder<QuranEndDrawerCubit, QuranEndDrawerState>(
        builder: (context, state) {
          return Drawer(
            width: context.width * 0.68,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: MainShellPage.navBarHeight + bottomInset),
                child: Column(
                  children: [
                    SizedBox(height: context.height * 0.01),
                    const QuranEndDrawerPagesTitles(),
                    Divider(color: context.themeColors.primary),
                    const QuranEndDrawerPages(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
