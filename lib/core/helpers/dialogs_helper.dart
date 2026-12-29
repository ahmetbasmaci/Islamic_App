import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/core/widget/space/space.dart';

import '../../features/quran/quran.dart';
import '../utils/resources/resources.dart';
import '../widget/buttons/buttons.dart';
import '../widget/dialogs/alert_dialog_ok_no.dart';

class DialogsHelper {
  DialogsHelper._();
  static Future<bool> showEnableLocationServiceDialog() async {
    bool okHitted = false;
    await showDialog(
      context: AppConstants.context,
      builder: (context) {
        final s = AppStrings.of(context);
        return AlertDialogOkNo(
          title: s.quranEnableLocationTitle,
          content: s.quranLocationPermissionContent,
          onOk: () async {
            okHitted = true;
            NavigatorHelper.pop();
          },
          onNo: () {
            NavigatorHelper.pop();
          },
        );
      },
    );
    return okHitted;
  }

  static Future<bool> showAllowAppToUseLocationDialog() async {
    bool okHitted = false;

    await showDialog(
      context: AppConstants.context,
      builder: (context) {
        final s = AppStrings.of(context);
        return AlertDialogOkNo(
          title: s.quranAllowLocationTitle,
          content: s.quranLocationPermissionContent,
          onOk: () async {
            okHitted = true;
            NavigatorHelper.pop();
          },
          onNo: () {
            NavigatorHelper.pop();
          },
        );
      },
    );
    return okHitted;
  }

  static Future<void> showCostumDialog({
    required BuildContext context,
    required Widget title,
    required Widget child,
    double? height,
    double? width,
  }) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          contentPadding: EdgeInsets.all(AppSizes.screenPadding),
          title: title,
          content: Container(
            decoration: BoxDecoration(
              // color: context.themeColors.background,
              borderRadius: BorderRadius.circular(AppSizes.cardRadius),
            ),
            height: height ?? context.height * .6,
            width: context.width,
            child: child,
          ),
        );
      },
    );
  }

  static Future<({bool remove, BookmarkCategory? category})?>
      showAddQuranPageMarkDialog(MarkedPage pageProp) async {
    ({bool remove, BookmarkCategory? category})? result;
    await showDialog<void>(
      context: AppConstants.context,
      builder: (dialogCtx) {
        final s = AppStrings.of(dialogCtx);
        final isDark = dialogCtx.isDark;
        BookmarkCategory selected = pageProp.category;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(
              pageProp.isMarked
                  ? s.quranRemovePageBookmarkTitle
                  : s.bookmarkChooseCategoryTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: BookmarkCategory.values.map((cat) {
                    final catColor = cat.color(isDark: isDark);
                    final isSelected = selected == cat;
                    return ChoiceChip(
                      selected: isSelected,
                      selectedColor: catColor.withValues(alpha: 0.2),
                      side: BorderSide(
                        color: isSelected ? catColor : context.theme.dividerColor,
                        width: isSelected ? 1.5 : 1,
                      ),
                      avatar: Icon(cat.icon, size: 17, color: catColor),
                      label: Text(
                        cat.localizedLabel(s),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isSelected ? catColor : null,
                        ),
                      ),
                      onSelected: (_) => setState(() => selected = cat),
                    );
                  }).toList(),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              if (pageProp.isMarked)
                TextButton.icon(
                  onPressed: () {
                    result = (remove: true, category: null);
                    Navigator.of(dialogCtx).pop();
                  },
                  icon: Icon(Icons.delete_outline_rounded,
                      size: 18, color: context.themeColors.error),
                  label: Text(
                    s.bookmarkRemoveButton,
                    style: TextStyle(color: context.themeColors.error),
                  ),
                )
              else
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(s.cancel),
                ),
              ElevatedButton(
                onPressed: () {
                  result = (remove: false, category: selected);
                  Navigator.of(dialogCtx).pop();
                },
                child: Text(
                  pageProp.isMarked
                      ? s.bookmarkUpdateCategoryButton
                      : s.quranAddPageBookmarkTitle,
                ),
              ),
            ],
          ),
        );
      },
    );
    return result;
  }

  static void showSelectAyahBotToatsDialog({
    required BuildContext context,
    required LongPressStartDetails details,
    required Ayah ayah,
  }) {
    BotToast.showAttachedWidget(
      target: details.globalPosition,
      animationDuration: const Duration(microseconds: 700),
      animationReverseDuration: const Duration(microseconds: 700),
      attachedBuilder: (cancel) => Card(
        color: AppConstants.context.themeColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
          child: BlocProvider.value(
            value: context.read<QuranAudioButtonCubit>(),
            child: BlocProvider.value(
              value: context.read<QuranReaderCubit>(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AddBookMarkButton(
                    isMarked: ayah.isMarked,
                    ayah: ayah,
                    onDone: () {
                      ayah.isMarked = !ayah.isMarked;
                      cancel();
                    },
                  ),
                  HorizontalSpace(AppSizes.spaceBetweanWidgets),
                  CopyButton(
                    content: ayah.text,
                    onDone: () => cancel(),
                  ),
                  HorizontalSpace(AppSizes.spaceBetweanWidgets),
                  AudioPlayPauseButton.multible(
                    startAyah: ayah,
                    onDone: () => cancel(),

                    //onPressed: () {
                    // cancel();
                    // List<Ayah> ayahsList = await HttpService.getSurah(surahNumber: ayah.surahNumber);
                    // _quranCtr.selectedPage.startAyahNum.value = ayah.ayahNumber;
                    // _quranCtr.selectedPage.endAyahNum.value = ayahsList.last.ayahNumber;
                    // _quranCtr.selectedPage.surahName.value = ayah.surahName;
                    // _quranCtr.selectedPage.surahNumber.value = ayah.surahNumber;
                    // _quranCtr.selectedPage.totalAyahsNum.value = ayahsList.length;
                    // _quranCtr.changeOnShownState(false);

                    // if (_httpCtr.downloadComplated.value) {
                    //   AudioService.playMultiAudio(ayahList: ayahsList);
                    // }
                    //},
                  ),
                  HorizontalSpace(AppSizes.spaceBetweanWidgets),
                  ShareButton(
                    content: ayah.text,
                    onDone: () => cancel(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
