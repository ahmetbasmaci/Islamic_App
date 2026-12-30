import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_models.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_sheet.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/quran/quran_cubit.dart';

import '../../domain/entities/tadabbur_note.dart';
import '../cubit/tadabbur_cubit.dart';
import '../widgets/tadabbur_editor_sheet.dart';

class TadabburPage extends StatefulWidget {
  const TadabburPage({super.key});

  @override
  State<TadabburPage> createState() => _TadabburPageState();
}

class _TadabburPageState extends State<TadabburPage> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TadabburCubit>().loadNotes();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _deleteWithUndo(BuildContext context, TadabburNote note) {
    final id = note.id;
    if (id == null) return;
    final cubit = context.read<TadabburCubit>();
    final s = AppStrings.of(context);
    cubit.deleteNote(id);
    HapticFeedback.lightImpact();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Text(s.tadabburDeletedToast),
          action: SnackBarAction(
            label: s.azkarUndoButton,
            onPressed: () => cubit.restoreNote(note),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return AppScaffold(
      title: s.tadabburTitle,
      usePadding: false,
      body: BlocBuilder<TadabburCubit, TadabburState>(
        builder: (context, state) {
          final items = state.filteredNotes;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: context.read<TadabburCubit>().setSearchQuery,
                  decoration: InputDecoration(
                    hintText: s.tadabburSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              context.read<TadabburCubit>().setSearchQuery('');
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    ChoiceChip(
                      selected: state.filterTag == null,
                      label: Text(s.tadabburAllTags),
                      onSelected: (_) =>
                          context.read<TadabburCubit>().setFilterTag(null),
                    ),
                    const SizedBox(width: 8),
                    ...TadabburTag.values.map((tag) {
                      final selected = state.filterTag == tag;
                      final accent = tag.accentColor(isDark: isDark);
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          selected: selected,
                          selectedColor: accent.withValues(alpha: isDark ? 0.26 : 0.14),
                          avatar: Icon(tag.icon, size: 16, color: accent),
                          label: Text(
                            tag.localizedLabel(s),
                            style: TextStyle(
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected ? accent : null,
                            ),
                          ),
                          onSelected: (_) => context
                              .read<TadabburCubit>()
                              .setFilterTag(selected ? null : tag),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: state.isLoading && state.notes.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.auto_stories_outlined,
                                      size: 32,
                                      color: primary,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    s.tadabburEmptyTitle,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    s.tadabburEmptySubtitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.5,
                                      color: context.themeColors.onBackground
                                          .withValues(alpha: 0.65),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, idx) => _buildNoteCard(
                              context: context,
                              note: items[idx],
                              surface: surface,
                              border: border,
                              isDark: isDark,
                              primary: primary,
                              s: s,
                            ),
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNoteCard({
    required BuildContext context,
    required TadabburNote note,
    required Color surface,
    required Color border,
    required bool isDark,
    required Color primary,
    required AppStrings s,
  }) {
    final accent = note.tag.accentColor(isDark: isDark);
    final ayahNumStr =
        context.isArabicLang ? note.ayahNumber.arabicNumber : '${note.ayahNumber}';
    final dateStr =
        '${note.updatedAt.year}-${note.updatedAt.month.toString().padLeft(2, '0')}-${note.updatedAt.day.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(note.tag.icon, size: 14, color: accent),
                    const SizedBox(width: 4),
                    Text(
                      note.tag.localizedLabel(s),
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.quranSurahAyahLabel(note.surahName, ayahNumStr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              Text(
                dateStr,
                style: TextStyle(
                  fontSize: 11,
                  color: context.themeColors.onBackground.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          if (note.ayahText.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8F4EB),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                note.ayahText.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: RiwayahCatalog.hafsFontFamily,
                  fontSize: 18,
                  height: 1.55,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            note.noteText,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: context.themeColors.onBackground,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            children: [
              TextButton.icon(
                onPressed: () {
                  context.read<QuranCubit>().goToPage(note.pageNumber - 1);
                  NavigatorHelper.pushReplacementNamed(AppRoutes.quran);
                },
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: Text(s.tadabburJumpToAyah, style: const TextStyle(fontSize: 12)),
              ),
              IconButton(
                tooltip: s.tadabburShareCard,
                icon: Icon(Icons.image_outlined, size: 19, color: primary),
                onPressed: () => ShareCardSheet.show(
                  context,
                  ShareCardPayload(
                    type: ShareCardType.ayah,
                    mainText: note.ayahText.trim(),
                    sourceLabel: s.quranSurahAyahLabel(note.surahName, ayahNumStr),
                    badgeLabel: note.tag.localizedLabel(s),
                    secondaryText: note.noteText,
                    fontFamily: RiwayahCatalog.hafsFontFamily,
                    plainTextFallback:
                        '${note.ayahText.trim()}\n[${note.surahName}: ${note.ayahNumber}]\n\n${note.noteText}',
                  ),
                ),
              ),
              IconButton(
                tooltip: s.tadabburEditAction,
                icon: const Icon(Icons.edit_outlined, size: 19),
                onPressed: () => TadabburEditorSheet.show(
                  context: context,
                  surahNumber: note.surahNumber,
                  ayahNumber: note.ayahNumber,
                  pageNumber: note.pageNumber,
                  surahName: note.surahName,
                  ayahText: note.ayahText,
                  existing: note,
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                icon: Icon(Icons.delete_outline_rounded,
                    size: 19, color: context.themeColors.error),
                onPressed: () => _deleteWithUndo(context, note),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
