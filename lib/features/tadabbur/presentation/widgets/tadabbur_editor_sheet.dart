import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_models.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_sheet.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';

import '../../domain/entities/tadabbur_note.dart';
import '../cubit/tadabbur_cubit.dart';

class TadabburEditorSheet extends StatefulWidget {
  final int surahNumber;
  final int ayahNumber;
  final int pageNumber;
  final String surahName;
  final String ayahText;
  final String? fontFamily;
  final TadabburNote? existing;

  const TadabburEditorSheet({
    super.key,
    required this.surahNumber,
    required this.ayahNumber,
    required this.pageNumber,
    required this.surahName,
    required this.ayahText,
    this.fontFamily,
    this.existing,
  });

  static Future<TadabburNote?> show({
    required BuildContext context,
    required int surahNumber,
    required int ayahNumber,
    required int pageNumber,
    required String surahName,
    required String ayahText,
    String? fontFamily,
    TadabburNote? existing,
  }) {
    final cubit = context.read<TadabburCubit>();
    return showModalBottomSheet<TadabburNote?>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: TadabburEditorSheet(
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
          pageNumber: pageNumber,
          surahName: surahName,
          ayahText: ayahText,
          fontFamily: fontFamily,
          existing: existing,
        ),
      ),
    );
  }

  @override
  State<TadabburEditorSheet> createState() => _TadabburEditorSheetState();
}

class _TadabburEditorSheetState extends State<TadabburEditorSheet> {
  late final TextEditingController _ctrl;
  late TadabburTag _selectedTag;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.existing?.noteText ?? '');
    _selectedTag = widget.existing?.tag ?? TadabburTag.reflection;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    final s = AppStrings.of(context);
    final saved = await context.read<TadabburCubit>().saveNote(
          existing: widget.existing,
          surahNumber: widget.surahNumber,
          ayahNumber: widget.ayahNumber,
          pageNumber: widget.pageNumber,
          surahName: widget.surahName,
          ayahText: widget.ayahText,
          noteText: text,
          tag: _selectedTag,
        );
    HapticFeedback.lightImpact();
    ToatsHelper.showSuccess(s.tadabburSavedToast);
    if (mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final sheetBg = AppThemes.cardSurface(context.theme.brightness);
    final primary = context.themeColors.primary;
    final ayahNumStr =
        context.isArabicLang ? widget.ayahNumber.arabicNumber : '${widget.ayahNumber}';
    final isEditing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: context.height * 0.86),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.edit_note_rounded, color: primary, size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isEditing ? s.tadabburEditAction : s.tadabburAddAction,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_ctrl.text.trim().isNotEmpty)
                      IconButton(
                        tooltip: s.tadabburShareCard,
                        icon: Icon(Icons.image_outlined, color: primary),
                        onPressed: () {
                          ShareCardSheet.show(
                            context,
                            ShareCardPayload(
                              type: ShareCardType.ayah,
                              mainText: widget.ayahText.trim(),
                              sourceLabel:
                                  s.quranSurahAyahLabel(widget.surahName, ayahNumStr),
                              badgeLabel: _selectedTag.localizedLabel(s),
                              secondaryText: _ctrl.text.trim(),
                              fontFamily: widget.fontFamily ??
                                  RiwayahCatalog.hafsFontFamily,
                              plainTextFallback:
                                  '${widget.ayahText.trim()}\n[${widget.surahName}: ${widget.ayahNumber}]\n\n${_ctrl.text.trim()}',
                            ),
                          );
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.14 : 0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: primary.withValues(alpha: 0.22)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.quranSurahAyahLabel(widget.surahName, ayahNumStr),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.ayahText.trim(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: widget.fontFamily ??
                              RiwayahCatalog.hafsFontFamily,
                          fontSize: 19,
                          height: 1.65,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: TadabburTag.values.map((tag) {
                    final selected = _selectedTag == tag;
                    final accent = tag.accentColor(isDark: isDark);
                    return ChoiceChip(
                      selected: selected,
                      selectedColor: accent.withValues(alpha: isDark ? 0.26 : 0.14),
                      side: BorderSide(
                        color: selected ? accent : Colors.grey.withValues(alpha: 0.3),
                      ),
                      avatar: Icon(tag.icon, size: 16, color: accent),
                      label: Text(
                        tag.localizedLabel(s),
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected ? accent : context.themeColors.onBackground,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedTag = tag);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ctrl,
                  minLines: 4,
                  maxLines: 8,
                  autofocus: !isEditing,
                  textInputAction: TextInputAction.newline,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: s.tadabburNoteHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _ctrl.text.trim().isEmpty || _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    s.tadabburSaveButton,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
