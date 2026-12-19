import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/utils/params/params.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';

/// Unified offline Quran audio downloads manager supporting EVERY Riwayah & reciter
/// on the exact same pattern:
///   1. Download any single Surah (1..114)
///   2. Download any complete Juz (1..30)
///   3. Download the complete Mushaf (all 114 Surahs)
/// Plus offline millisecond timing pre-caching, storage tracking, and cleanup.
class AudioDownloadsManagerPage extends StatefulWidget {
  const AudioDownloadsManagerPage({super.key});

  @override
  State<AudioDownloadsManagerPage> createState() => _AudioDownloadsManagerPageState();
}

class _AudioDownloadsManagerPageState extends State<AudioDownloadsManagerPage> {
  late QiraahRiwayah _riwayah;
  late QuranReader _selectedReader;
  int _selectedJuz = 30;
  Set<int> _downloadedSurahs = {};
  int _usedBytes = 0;
  bool _loadingStats = true;
  bool _onlyDownloaded = false;
  String _searchQuery = '';

  final Map<int, double> _downloadingProgress = {};
  bool _batchDownloading = false;
  bool _cancelBatchRequested = false;
  String _batchStatusLabel = '';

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

  String _fmtNum(BuildContext ctx, int n) => ctx.isArabicLang ? n.arabicNumber : '$n';

  String _formatStorageSize(BuildContext ctx, int bytes) {
    final s = AppStrings.of(ctx);
    if (bytes <= 0) return s.quranStorageSizeZeroMb;
    final mb = bytes / (1024 * 1024);
    if (mb < 1) {
      final kb = (bytes / 1024).round();
      return s.quranStorageSizeKb(_fmtNum(ctx, kb));
    }
    return s.quranStorageSizeMb(mb.toStringAsFixed(1));
  }

  List<int> _surahNumbersInJuz(int juz) {
    final allSurahs = context.read<QuranCubit>().allSurahs;
    final result = <int>[];
    for (final s in allSurahs) {
      if (s.ayahs.any((a) => a.juz == juz)) {
        result.add(s.number);
      }
    }
    return result;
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
          ToatsHelper.showError(
            AppStrings.of(context).quranDownloadSurahFailed(failure.message),
          );
        }
      },
      (stream) async {
        try {
          await for (final progress in stream) {
            if (!mounted) break;
            setState(() => _downloadingProgress[surahNumber] = progress);
          }
          ok = true;
        } catch (_) {
          if (mounted) {
            ToatsHelper.showError(AppStrings.of(context).quranDownloadInterrupted);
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

  Future<void> _downloadSurahBatch({
    required List<int> surahNumbers,
    required String batchTitle,
  }) async {
    if (_batchDownloading) {
      setState(() => _cancelBatchRequested = true);
      return;
    }

    final s = AppStrings.of(context);
    final pending = surahNumbers.where((n) => !_downloadedSurahs.contains(n)).toList();
    if (pending.isEmpty) {
      ToatsHelper.show(s.quranAllBatchSurahsAlreadyDownloaded(batchTitle));
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _batchDownloading = true;
      _cancelBatchRequested = false;
      _batchStatusLabel = s.quranBatchDownloadingProgress(
        batchTitle,
        _fmtNum(context, 0),
        _fmtNum(context, pending.length),
      );
    });

    int completedCount = 0;
    for (final surah in pending) {
      if (_cancelBatchRequested || !mounted) break;
      setState(() {
        _batchStatusLabel = AppStrings.of(context).quranBatchDownloadingProgress(
          batchTitle,
          _fmtNum(context, completedCount),
          _fmtNum(context, pending.length),
        );
      });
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
      _batchStatusLabel = '';
    });
    if (completedCount > 0) {
      ToatsHelper.show(
        AppStrings.of(context).quranBatchDownloadedResult(
          _fmtNum(context, completedCount),
          batchTitle,
        ),
      );
    }
  }

  Future<void> _confirmAndDownloadFullQuran() async {
    if (_batchDownloading) {
      setState(() => _cancelBatchRequested = true);
      return;
    }
    final s = AppStrings.of(context);
    final remainingCount = 114 - _downloadedSurahs.length;
    if (remainingCount <= 0) {
      ToatsHelper.show(s.quranFullMushafAlreadyDownloaded);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        final ds = AppStrings.of(dialogCtx);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            ds.quranDownloadFullQuranTitle,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            ds.quranDownloadFullQuranConfirm(
              _fmtNum(dialogCtx, remainingCount),
              _selectedReader.translatedName,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: Text(ds.cancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: Text(ds.quranStartDownload),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await _downloadSurahBatch(
        surahNumbers: List<int>.generate(114, (i) => i + 1),
        batchTitle: AppStrings.of(context).quranFullQuranBatchTitle,
      );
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
      ToatsHelper.show(
        AppStrings.of(context).quranSurahFilesDeleted(surah.name.removeTashkil.trim()),
      );
    }
  }

  Future<void> _confirmClearReaderCache() async {
    final s = AppStrings.of(context);
    if (_downloadedSurahs.isEmpty && _usedBytes == 0) {
      ToatsHelper.show(s.quranNoAudioForReader);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        final ds = AppStrings.of(dialogCtx);
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            ds.quranClearReaderCacheTitle,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            ds.quranClearReaderCacheConfirm(
              _selectedReader.translatedName,
              _formatStorageSize(dialogCtx, _usedBytes),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: Text(ds.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.themeColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: Text(ds.quranDeleteAll),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await GetItManager.instance.filesService.clearReaderAudioCache(_selectedReader);
      await _refreshStats();
      if (mounted) {
        ToatsHelper.show(AppStrings.of(context).quranReaderCacheCleared);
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
    final error = context.themeColors.error;
    final onBg = context.themeColors.onBackground;

    final readersForRiwayah = QuranReadersExtentions.readersForRiwayah(_riwayah);
    final allSurahs = context.read<QuranCubit>().allSurahs;
    final queryNorm = _searchQuery.trim().removeTashkil;
    final filteredSurahs = allSurahs.where((s) {
      if (_onlyDownloaded && !_downloadedSurahs.contains(s.number)) return false;
      if (queryNorm.isEmpty) return true;
      return s.name.removeTashkil.contains(queryNorm) || s.number.toString() == queryNorm;
    }).toList(growable: false);

    final s = AppStrings.of(context);
    return AppScaffold(
      title: s.quranAudioDownloadsTitle,
      usePadding: false,
      body: Column(
        children: [
          // Unified Controls Card (Riwayah -> Reciter -> Storage -> Juz / Full Quran Download)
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
                              profile.localizedName(s),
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
                const SizedBox(height: 10),
                // Reciter Picker
                AppModernDropdown<QuranReader>(
                  value: _selectedReader,
                  items: readersForRiwayah
                      .map(
                        (r) => AppModernDropdownItem<QuranReader>(
                          value: r,
                          label: r.translatedName,
                        ),
                      )
                      .toList(),
                  leadingIcon: Icons.record_voice_over_rounded,
                  onChanged: (reader) {
                    if (_batchDownloading) return;
                    setState(() => _selectedReader = reader);
                    _refreshStats();
                  },
                ),
                const SizedBox(height: 10),
                // Storage & Count Stats Row
                Row(
                  children: [
                    _statPill(
                      icon: Icons.folder_zip_outlined,
                      label: _loadingStats ? '...' : _formatStorageSize(context, _usedBytes),
                      color: primary,
                      isDark: context.isDark,
                    ),
                    const SizedBox(width: 8),
                    _statPill(
                      icon: Icons.download_done_rounded,
                      label: _loadingStats
                          ? '...'
                          : s.quranDownloadedSurahsCount(
                              _fmtNum(context, _downloadedSurahs.length),
                            ),
                      color: success,
                      isDark: context.isDark,
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _batchDownloading ? null : _confirmClearReaderCache,
                      icon: Icon(Icons.delete_sweep_outlined, size: 17, color: error),
                      label: Text(
                        s.quranClearAction,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: error),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Batch Progress Banner OR Unified Juz + Full Quran Controls
                if (_batchDownloading)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: context.isDark ? 0.18 : 0.09),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: primary.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(primary),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _batchStatusLabel,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _cancelBatchRequested = true),
                          child: Text(
                            s.quranStopAction,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // Download any complete Juz (1..30)
                  Row(
                    children: [
                      SizedBox(
                        width: 128,
                        child: AppModernDropdown<int>(
                          value: _selectedJuz,
                          compact: true,
                          minMenuWidth: 145,
                          menuTitle: s.quranSelectJuz,
                          items: List.generate(
                            30,
                            (i) => AppModernDropdownItem<int>(
                              value: i + 1,
                              label: s.quranJuzNumber(_fmtNum(context, i + 1)),
                            ),
                          ),
                          onChanged: (v) => setState(() => _selectedJuz = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _downloadSurahBatch(
                            surahNumbers: _surahNumbersInJuz(_selectedJuz),
                            batchTitle: s.quranJuzNumber(_fmtNum(context, _selectedJuz)),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: secondary,
                            side: BorderSide(color: secondary.withValues(alpha: 0.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          icon: const Icon(Icons.layers_outlined, size: 17),
                          label: Text(
                            s.quranDownloadFullJuz,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Download Complete Mushaf (all 114 surahs)
                  ElevatedButton.icon(
                    onPressed: _confirmAndDownloadFullQuran,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    icon: const Icon(Icons.cloud_download_rounded, size: 18),
                    label: Text(
                      s.quranDownloadFullQuranButton,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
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
                      hintText: s.quranSearchSurahDownloadHint,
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
                    s.quranDownloadedFilter,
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

          // 114-Surah Download List
          Expanded(
            child: filteredSurahs.isEmpty
                ? Center(
                    child: Text(
                      _onlyDownloaded
                          ? s.quranNoDownloadedSurahsForReader
                          : s.quranNoMatchingSurahs,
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
                            color: isDownloaded ? success.withValues(alpha: 0.35) : border,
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
                                        ? s.quranDownloadedWithTimingsAyahCount(
                                            _fmtNum(context, surah.ayahs.length),
                                          )
                                        : s.quranAyahCountLabel(
                                            _fmtNum(context, surah.ayahs.length),
                                          ),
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
                                tooltip: s.quranDeleteSurahTooltip,
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: error.withValues(alpha: 0.85),
                                  size: 21,
                                ),
                                onPressed: () => _deleteSingleSurah(surah),
                              )
                            else
                              IconButton(
                                tooltip: s.quranDownloadSurahTooltip,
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
