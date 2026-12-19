import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/utils/params/params.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';

/// Unified offline Quran audio downloads manager supporting both Hafs (EveryAyah)
/// and Shu'bah (MP3Quran) reciters, with storage tracking, Juz 'Amma batch download,
/// and per-surah / per-reciter cache cleanup.
class AudioDownloadsManagerPage extends StatefulWidget {
  const AudioDownloadsManagerPage({super.key});

  @override
  State<AudioDownloadsManagerPage> createState() => _AudioDownloadsManagerPageState();
}

class _AudioDownloadsManagerPageState extends State<AudioDownloadsManagerPage> {
  late QiraahRiwayah _riwayah;
  late QuranReader _selectedReader;
  Set<int> _downloadedSurahs = {};
  int _usedBytes = 0;
  bool _loadingStats = true;
  bool _onlyDownloaded = false;
  String _searchQuery = '';

  final Map<int, double> _downloadingProgress = {};
  bool _batchDownloading = false;
  bool _cancelBatchRequested = false;

  @override
  void initState() {
    super.initState();
    _riwayah = context.read<MushafQiraatCubit>().state.activeRiwayah;
    final currentReader = context.read<QuranReaderCubit>().state.selectedQuranReader;
    final readers = QuranReadersExtentions.readersForRiwayah(_riwayah);
    _selectedReader = readers.contains(currentReader) ? currentReader : readers.first;
    _refreshStats();
  }

  Future<void> _refreshStats() async {
    setState(() => _loadingStats = true);
    final files = GetItManager.instance.filesService;
    final downloaded = await files.getDownloadedSurahNumbers(_selectedReader);
    final bytes = await files.getAudioStorageBytesForReader(_selectedReader);
    if (!mounted) return;
    setState(() {
      _downloadedSurahs = downloaded;
      _usedBytes = bytes;
      _loadingStats = false;
    });
  }

  String _formatStorageSize(int bytes) {
    if (bytes <= 0) return '٠ م.ب';
    final mb = bytes / (1024 * 1024);
    if (mb < 1) {
      final kb = (bytes / 1024).round();
      return '${kb.arabicNumber} ك.ب';
    }
    return '${mb.toStringAsFixed(1)} م.ب';
  }

  Future<bool> _downloadSingleSurah(int surahNumber) async {
    if (_downloadingProgress.containsKey(surahNumber)) return false;
    setState(() => _downloadingProgress[surahNumber] = 0.01);

    final useCase = GetItManager.instance.downloadReaderSurahUseCase;
    final result = await useCase.call(
      DownloadSurahParams(surahNumber: surahNumber, quranReader: _selectedReader),
    );

    bool ok = false;
    await result.fold(
      (failure) async {
        if (mounted) {
          ToatsHelper.showError('تعذر تحميل السورة: ${failure.message}');
        }
      },
      (stream) async {
        try {
          await for (final progress in stream) {
            if (!mounted) break;
            setState(() => _downloadingProgress[surahNumber] = progress);
          }
          ok = true;
        } catch (e) {
          if (mounted) {
            ToatsHelper.showError('انقطع التحميل — تأكد من الاتصال بالإنترنت');
          }
        }
      },
    );

    if (mounted) {
      setState(() => _downloadingProgress.remove(surahNumber));
      await _refreshStats();
    }
    return ok;
  }

  Future<void> _downloadJuzAmma() async {
    if (_batchDownloading) {
      setState(() => _cancelBatchRequested = true);
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _batchDownloading = true;
      _cancelBatchRequested = false;
    });

    int completedCount = 0;
    for (int surah = 78; surah <= 114; surah++) {
      if (_cancelBatchRequested || !mounted) break;
      if (_downloadedSurahs.contains(surah)) continue;
      final ok = await _downloadSingleSurah(surah);
      if (ok) {
        completedCount++;
      } else {
        break;
      }
    }

    if (!mounted) return;
    setState(() {
      _batchDownloading = false;
      _cancelBatchRequested = false;
    });
    if (completedCount > 0) {
      ToatsHelper.show('تم تحميل ${completedCount.arabicNumber} سورة من جزء عمّ');
    }
  }

  Future<void> _deleteSingleSurah(Surah surah) async {
    HapticFeedback.selectionClick();
    await GetItManager.instance.filesService.deleteDownloadedSurahAudio(
      surah.number,
      _selectedReader,
    );
    await _refreshStats();
    if (mounted) {
      ToatsHelper.show('تم حذف ملفات ${surah.name.removeTashkil.trim()}');
    }
  }

  Future<void> _confirmClearReaderCache() async {
    if (_downloadedSurahs.isEmpty && _usedBytes == 0) {
      ToatsHelper.show('لا توجد ملفات صوتية محمّلة لهذا القارئ');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('مسح ذاكرة القارئ', style: TextStyle(fontWeight: FontWeight.w700)),
          content: Text(
            'سيتم حذف جميع السور المحمّلة للقارئ «${_selectedReader.translatedName}» (${_formatStorageSize(_usedBytes)}). يمكنك إعادة تحميلها في أي وقت.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.themeColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('حذف الكل'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await GetItManager.instance.filesService.clearReaderAudioCache(_selectedReader);
      await _refreshStats();
      if (mounted) {
        ToatsHelper.show('تم تفريغ ذاكرة القارئ بنجاح');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final success = context.themeColors.success;
    final onBg = context.themeColors.onBackground;

    final readersForRiwayah = QuranReadersExtentions.readersForRiwayah(_riwayah);
    final allSurahs = context.read<QuranCubit>().allSurahs;
    final queryNorm = _searchQuery.trim().removeTashkil;
    final filteredSurahs = allSurahs.where((s) {
      if (_onlyDownloaded && !_downloadedSurahs.contains(s.number)) return false;
      if (queryNorm.isEmpty) return true;
      return s.name.removeTashkil.contains(queryNorm) ||
          s.number.toString() == queryNorm;
    }).toList(growable: false);

    return AppScaffold(
      title: 'إدارة تحميل التلاوات',
      usePadding: false,
      body: Column(
        children: [
          // Header Card: Riwayah Switch + Reciter Dropdown + Storage Stats + Batch Actions
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Riwayah Segmented Switch
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: onBg.withValues(alpha: context.isDark ? 0.08 : 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: RiwayahCatalog.all.map((profile) {
                      final active = profile.riwayah == _riwayah;
                      return Expanded(
                        child: GestureDetector(
                          onTap: _batchDownloading
                              ? null
                              : () {
                                  if (active) return;
                                  HapticFeedback.selectionClick();
                                  final nextReaders =
                                      QuranReadersExtentions.readersForRiwayah(profile.riwayah);
                                  setState(() {
                                    _riwayah = profile.riwayah;
                                    _selectedReader = nextReaders.first;
                                  });
                                  _refreshStats();
                                },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              profile.nameAr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : onBg.withValues(alpha: 0.78),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                // Reciter Picker using AppModernDropdown
                AppModernDropdown<QuranReader>(
                  value: _selectedReader,
                  items: readersForRiwayah
                      .map((r) => AppModernDropdownItem<QuranReader>(
                            value: r,
                            label: r.translatedName,
                          ))
                      .toList(),
                  leadingIcon: Icons.record_voice_over_rounded,
                  onChanged: (reader) {
                    if (_batchDownloading) return;
                    setState(() => _selectedReader = reader);
                    _refreshStats();
                  },
                ),
                const SizedBox(height: 12),
                // Storage & Count Stats Row
                Row(
                  children: [
                    _statPill(
                      icon: Icons.folder_zip_outlined,
                      label: _loadingStats ? '...' : _formatStorageSize(_usedBytes),
                      color: primary,
                      isDark: context.isDark,
                    ),
                    const SizedBox(width: 8),
                    _statPill(
                      icon: Icons.download_done_rounded,
                      label: _loadingStats
                          ? '...'
                          : '${_downloadedSurahs.length.arabicNumber} / ١١٤ سورة',
                      color: success,
                      isDark: context.isDark,
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _batchDownloading ? null : _confirmClearReaderCache,
                      icon: Icon(
                        Icons.delete_sweep_outlined,
                        size: 18,
                        color: context.themeColors.error,
                      ),
                      label: Text(
                        'تفريغ',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: context.themeColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Batch Juz Amma Download Button
                OutlinedButton.icon(
                  onPressed: _downloadJuzAmma,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _batchDownloading ? context.themeColors.error : secondary,
                    side: BorderSide(
                      color: (_batchDownloading ? context.themeColors.error : secondary)
                          .withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: Icon(
                    _batchDownloading ? Icons.stop_circle_outlined : Icons.cloud_download_outlined,
                    size: 18,
                  ),
                  label: Text(
                    _batchDownloading
                        ? 'إيقاف تحميل جزء عمّ...'
                        : 'تحميل جزء عمّ بالكامل أوفلاين (٣٧ سورة)',
                    style: const TextStyle(fontSize: 12.8, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),

          // Search + Downloaded-Only Filter Row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'ابحث عن سورة...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  selected: _onlyDownloaded,
                  selectedColor: primary.withValues(alpha: 0.16),
                  checkmarkColor: primary,
                  label: Text(
                    'المحمّلة',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _onlyDownloaded ? primary : onBg,
                    ),
                  ),
                  onSelected: (v) => setState(() => _onlyDownloaded = v),
                ),
              ],
            ),
          ),

          // Surah List
          Expanded(
            child: filteredSurahs.isEmpty
                ? Center(
                    child: Text(
                      _onlyDownloaded
                          ? 'لا توجد سور محمّلة لهذا القارئ بعد'
                          : 'لا توجد سور مطابقة للبحث',
                      style: TextStyle(color: onBg.withValues(alpha: 0.6), fontSize: 14),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    itemCount: filteredSurahs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final surah = filteredSurahs[index];
                      final isDownloaded = _downloadedSurahs.contains(surah.number);
                      final progress = _downloadingProgress[surah.number];
                      final isDownloading = progress != null;
                      final cleanName = surah.name.removeTashkil.trim();

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDownloaded
                                ? success.withValues(alpha: 0.35)
                                : border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: (isDownloaded ? success : primary)
                                    .withValues(alpha: context.isDark ? 0.2 : 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                surah.number.arabicNumber,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDownloaded ? success : primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cleanName,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: onBg,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isDownloaded
                                        ? 'جاهزة للاستماع بدون إنترنت • ${surah.ayahs.length.arabicNumber} آية'
                                        : '${surah.ayahs.length.arabicNumber} آية',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      color: isDownloaded
                                          ? success
                                          : onBg.withValues(alpha: 0.56),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isDownloading)
                              SizedBox(
                                width: 38,
                                height: 38,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CircularProgressIndicator(
                                      value: progress > 0.02 ? progress : null,
                                      strokeWidth: 2.8,
                                      valueColor: AlwaysStoppedAnimation<Color>(primary),
                                    ),
                                    Text(
                                      '${(progress * 100).round()}%',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (isDownloaded)
                              IconButton(
                                tooltip: 'حذف السورة',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: context.themeColors.error.withValues(alpha: 0.85),
                                  size: 21,
                                ),
                                onPressed: () => _deleteSingleSurah(surah),
                              )
                            else
                              IconButton(
                                tooltip: 'تحميل السورة',
                                icon: Icon(
                                  Icons.download_for_offline_outlined,
                                  color: primary,
                                  size: 23,
                                ),
                                onPressed: () => _downloadSingleSurah(surah.number),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statPill({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
