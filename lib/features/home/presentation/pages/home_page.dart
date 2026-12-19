import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/local/l10n.dart';
import '../../../../core/utils/resources/app_constants.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../cubit/cubit_quran/cubit_home/home_cubit.dart';
import '../widgets/home_page_body.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    context.read<HomeCubit>().updateLastOpenedPageId();
    context.read<HomeCubit>().updatePrayerTimesOnLoad();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppConstants.systemUiOverlayStyleDefault,
      child: AppScaffold(
        title: AppStrings.of(context).mainPageTitle,
        usePadding: false,
        isRootTab: true,
        showSettingsBtn: true,
        showDrawerBtn: false,
        body: const HomePageBody(),
      ),
    );
  }
}
