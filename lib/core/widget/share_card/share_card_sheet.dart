import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';

import 'share_card_models.dart';
import 'share_card_preview_widget.dart';

class ShareCardSheet extends StatefulWidget {
  final ShareCardPayload payload;

  const ShareCardSheet({
    super.key,
    required this.payload,
  });

  static Future<void> show(BuildContext context, ShareCardPayload payload) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShareCardSheet(payload: payload),
    );
  }

  @override
  State<ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends State<ShareCardSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  ShareCardPalette _palette = ShareCardPalette.emeraldGold;
  ShareCardFormat _format = ShareCardFormat.story9x16;
  bool _showSecondary = true;
  bool _isExporting = false;

  Future<void> _shareAsImage(BuildContext btnContext) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    HapticFeedback.lightImpact();
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Share card render boundary not ready');
      }
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed encoding PNG bytes');
      }
      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/zad_almumin_card_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(pngBytes, flush: true);

      if (!btnContext.mounted) return;
      final box = btnContext.findRenderObject() as RenderBox?;
      final origin = box != null && box.hasSize
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: widget.payload.sourceLabel,
        sharePositionOrigin: origin,
      );
    } catch (_) {
      if (mounted) {
        ToatsHelper.showError(AppStrings.of(context).shareCardError);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _shareAsText(BuildContext btnContext) {
    final box = btnContext.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    Share.share(widget.payload.plainTextFallback, sharePositionOrigin: origin);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final sheetBg = isDark ? const Color(0xFF171C19) : const Color(0xFFFFFCF5);
    final hasSecondary = widget.payload.secondaryText?.trim().isNotEmpty ?? false;

    return Container(
      constraints: BoxConstraints(maxHeight: context.height * 0.90),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Icon(Icons.image_outlined, color: primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.shareCardSheetTitle,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  children: [
                    Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Container(
                          constraints: BoxConstraints(
                            maxHeight: _format == ShareCardFormat.story9x16 ? 390 : 320,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: RepaintBoundary(
                                key: _boundaryKey,
                                child: ShareCardPreviewWidget(
                                  payload: widget.payload,
                                  palette: _palette,
                                  format: _format,
                                  showSecondaryText: _showSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Palette selector row
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: ShareCardPalette.values.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, idx) {
                          final p = ShareCardPalette.values[idx];
                          final selected = p == _palette;
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _palette = p);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: selected
                                    ? primary.withValues(alpha: 0.14)
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : Colors.black.withValues(alpha: 0.04)),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: selected ? primary : Colors.transparent,
                                  width: 1.4,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(colors: p.gradientColors),
                                      border: Border.all(color: p.accentColor, width: 1.4),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    p.localizedName(s),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight:
                                          selected ? FontWeight.w800 : FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Format & optional secondary text toggles
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Text(s.shareCardFormatStory),
                            selected: _format == ShareCardFormat.story9x16,
                            onSelected: (_) =>
                                setState(() => _format = ShareCardFormat.story9x16),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: Text(s.shareCardFormatSquare),
                            selected: _format == ShareCardFormat.square1x1,
                            onSelected: (_) =>
                                setState(() => _format = ShareCardFormat.square1x1),
                          ),
                        ),
                      ],
                    ),
                    if (hasSecondary)
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          s.shareCardIncludeExplanation,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        value: _showSecondary,
                        activeThumbColor: primary,
                        onChanged: (v) => setState(() => _showSecondary = v),
                      ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (btnCtx) => OutlinedButton.icon(
                        onPressed: () => _shareAsText(btnCtx),
                        icon: const Icon(Icons.text_fields_rounded, size: 18),
                        label: Text(s.shareCardShareText),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Builder(
                      builder: (btnCtx) => ElevatedButton.icon(
                        onPressed: _isExporting ? null : () => _shareAsImage(btnCtx),
                        icon: _isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.share_rounded, size: 18),
                        label: Text(s.shareCardShareImage),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
