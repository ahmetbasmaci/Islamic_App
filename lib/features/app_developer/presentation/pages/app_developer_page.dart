import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/features/app_developer/app_developer.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../../core/widget/screen_loading_layer.dart';

class AppDeveloperPage extends StatelessWidget {
  const AppDeveloperPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AppDeveloperCubit, AppDeveloperState>(
      listener: (context, state) {
        if (state is AppDeveloperSuccesState) {
          ToatsHelper.show('تم إرسال الرسالة بنجاح');
        } else if (state is AppDeveloperErrorMessage) {
          ToatsHelper.showError('حدث خطأ ما الرجاء المحاولة مرة أخرى => [${state.message}]');
        }
      },
      builder: (context, state) {
        return ScreenLoadingLayer(
          isLoading: state is AppDeveloperLoadingState,
          child: AppScaffold(
            title: 'مطور التطبيق',
            usePadding: false,
            body: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: _buildBody(context),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: [
        AppFadeSlideIn(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                Image.asset(AppImages.developer_3d, height: 150, fit: BoxFit.contain),
                const SizedBox(height: 12),
                Text(
                  'مرحباً، أنا مطور البرنامج (أحمد بصمه جي)',
                  textAlign: TextAlign.center,
                  style: context.theme.textTheme.titleMedium?.copyWith(color: primary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    const Text('تواصل معي عبر البريد:'),
                    SelectableText(
                      AppConstants.developerEmail,
                      style: AppStyles.bodyMediumBold(context).copyWith(
                        color: context.themeColors.secondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        AppFadeSlideIn(
          index: 1,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'اكتب ملاحظاتك واقتراحاتك لتحسين التطبيق',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                ),
                SizedBox(height: 14),
                AppDeveloperAddNameTextField(),
                SizedBox(height: 12),
                AppDeveloperAddMessageTextField(),
                SizedBox(height: 16),
                AppDeveloperSubmitButton(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
