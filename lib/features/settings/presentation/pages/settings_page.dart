import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/helpers/toats_helper.dart';
import '../../../../core/services/app_backup_service.dart';
import '../../../../core/utils/app_router.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../../src/injection_container.dart';
import '../../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../../locale/cubit/locale_cubit.dart';
import '../../../locale/widgets/locale_list_tile.dart';
import '../../../pray_times/presentation/cubit/pray_times_cubit.dart';
import '../../../quran/presentation/cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import '../../../tadabbur/presentation/cubit/tadabbur_cubit.dart';
import '../../../theme/cubit/theme_cubit.dart';
import '../../../theme/widgets/theme_list_tile.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  AppBackupService _backupService() => AppBackupService(
        localStorage: GetItManager.instance.localStorage,
        databaseManager: GetItManager.instance.databaseManager,
      );

  Future<void> _exportBackup(BuildContext context) async {
    final s = AppStrings.of(context);
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null && box.hasSize
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      final file = await _backupService().writeBackupTempFile();
      await Share.shareXFiles(
        [XFile(file.path)],
        text: s.backupExportTitle,
        sharePositionOrigin: origin,
      );
    } catch (_) {
      ToatsHelper.showError(s.backupExportFailedToast);
    }
  }

  Future<void> _copyBackupText(BuildContext context) async {
    final s = AppStrings.of(context);
    try {
      final jsonText = await _backupService().exportBackupJson();
      await Clipboard.setData(ClipboardData(text: jsonText));
      ToatsHelper.showSuccess(s.backupCopiedToast);
    } catch (_) {
      ToatsHelper.showError(s.backupExportFailedToast);
    }
  }

  Future<void> _openRestoreDialog(BuildContext context) async {
    final s = AppStrings.of(context);
    final ctrl = TextEditingController();
    final service = _backupService();

    final rawJson = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(s.backupRestoreTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: ctrl,
                minLines: 4,
                maxLines: 8,
                decoration: InputDecoration(
                  hintText: s.backupRestoreDialogHint,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final data = await Clipboard.getData('text/plain');
                  if (data?.text != null && data!.text!.isNotEmpty) {
                    ctrl.text = data.text!;
                  }
                },
                icon: const Icon(Icons.paste_rounded, size: 17),
                label: Text(s.backupPasteFromClipboard),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(ctrl.text.trim()),
            child: Text(s.backupRestoreConfirmButton),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (rawJson == null || rawJson.isEmpty || !context.mounted) return;
    final preview = service.parseAndVerify(rawJson);
    if (preview == null) {
      ToatsHelper.showError(s.backupRestoreInvalidToast);
      return;
    }

    final isAr = context.isArabicLang;
    String numStr(int n) => isAr ? n.arabicNumber : '$n';

    final summaryText = preview.tadabburCount > 0
        ? '${s.backupPreviewSummary(numStr(preview.khatmahPage), numStr(preview.bookmarksCount), numStr(preview.favoritesCount))}\n• ${s.backupSummaryTadabburCount(numStr(preview.tadabburCount))}'
        : s.backupPreviewSummary(
            numStr(preview.khatmahPage),
            numStr(preview.bookmarksCount),
            numStr(preview.favoritesCount),
          );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(s.backupPreviewTitle),
        content: Text(
          summaryText,
          style: const TextStyle(height: 1.55),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(s.backupRestoreConfirmButton),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await service.restoreFromPreview(preview);
    if (!context.mounted) return;

    try {
      context.read<ThemeCubit>().getSavedTheme();
      context.read<LocaleCubit>().getSavedLocale();
      context.read<KhatmahCubit>().loadPlan();
      context.read<TadabburCubit>().loadNotes();
      context.read<MushafQiraatCubit>().loadSavedPreferences();
      context.read<PrayTimesCubit>().updateTodayPrayerTimes();
    } catch (_) {}

    ToatsHelper.showSuccess(s.backupRestoreSuccessToast);
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final strings = AppStrings.of(context);
    final primary = context.themeColors.primary;

    return AppScaffold(
      title: strings.settings,
      usePadding: false,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        children: [
          AppFadeSlideIn(
            index: 0,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, bottom: 8),
              child: Text(
                strings.appSettingsAppearanceSection,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ),
          ),
          AppFadeSlideIn(
            index: 1,
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  const ThemeListTile(),
                  Divider(height: 1, indent: 16, endIndent: 16, color: border),
                  const LocaleListTile(),
                  Divider(height: 1, indent: 16, endIndent: 16, color: border),
                  ListTile(
                    leading: Icon(Icons.explore_outlined, color: primary),
                    title: Text(strings.settingsReplayOnboardingTitle),
                    subtitle: Text(strings.settingsReplayOnboardingSubtitle),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
                    onTap: () => NavigatorHelper.pushNamed(AppRoutes.onboarding),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          AppFadeSlideIn(
            index: 2,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, bottom: 8),
              child: Text(
                strings.settingsDataBackupSection,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ),
          ),
          AppFadeSlideIn(
            index: 3,
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.cloud_upload_outlined, color: primary),
                    title: Text(strings.backupExportTitle),
                    subtitle: Text(strings.backupExportSubtitle),
                    trailing: IconButton(
                      tooltip: strings.backupCopyTextButton,
                      icon: const Icon(Icons.copy_rounded, size: 20),
                      onPressed: () => _copyBackupText(context),
                    ),
                    onTap: () => _exportBackup(context),
                  ),
                  Divider(height: 1, indent: 16, endIndent: 16, color: border),
                  ListTile(
                    leading: Icon(Icons.restore_rounded, color: primary),
                    title: Text(strings.backupRestoreTitle),
                    subtitle: Text(strings.backupRestoreSubtitle),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
                    onTap: () => _openRestoreDialog(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
