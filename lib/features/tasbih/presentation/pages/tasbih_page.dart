import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/src/injection_container.dart';

/// Tactile Smart Digital Tasbih with radial progress counter, custom dhikr
/// support, target cycles (33 / 100 / ∞), haptic milestones, and persisted
/// daily & all-time counters.
class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> with SingleTickerProviderStateMixin {
  static const List<String> _defaultPhrases = [
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللَّهُ أَكْبَرُ',
    'لَا إِلَهَ إِلَّا اللَّهُ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
  ];

  late List<String> _phrases;
  int _selectedIndex = 0;
  int _currentCount = 0;
  int _target = 33; // 33, 100, or 0 for unlimited
  int _cycleCount = 0;
  int _todayTotal = 0;
  int _allTimeTotal = 0;
  bool _hapticEnabled = true;
  bool _justHitMilestone = false;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _phrases = List<String>.from(_defaultPhrases);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 130),
    );
    _pulseScale = Tween<double>(begin: 1.0, end: 0.94).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );
    _loadSavedState();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  void _loadSavedState() {
    try {
      final raw = GetItManager.instance.localStorage.read<Map>(AppStorageKeys.tasbihState);
      if (raw == null) return;
      final savedDay = raw['dayKey']?.toString() ?? '';
      final savedPhrases = (raw['customPhrases'] as List?)?.map((e) => e.toString()).toList() ?? [];
      for (final p in savedPhrases) {
        if (p.trim().isNotEmpty && !_phrases.contains(p)) {
          _phrases.add(p);
        }
      }
      _selectedIndex = ((raw['selectedIndex'] as num?)?.toInt() ?? 0).clamp(0, _phrases.length - 1);
      _currentCount = (raw['currentCount'] as num?)?.toInt() ?? 0;
      _target = (raw['target'] as num?)?.toInt() ?? 33;
      _cycleCount = (raw['cycleCount'] as num?)?.toInt() ?? 0;
      _allTimeTotal = (raw['allTimeTotal'] as num?)?.toInt() ?? 0;
      _todayTotal = savedDay == _todayKey() ? ((raw['todayTotal'] as num?)?.toInt() ?? 0) : 0;
      _hapticEnabled = raw['hapticEnabled'] as bool? ?? true;
    } catch (_) {}
  }

  void _persistState() {
    final customOnly = _phrases.where((p) => !_defaultPhrases.contains(p)).toList();
    GetItManager.instance.localStorage.write(AppStorageKeys.tasbihState, {
      'dayKey': _todayKey(),
      'selectedIndex': _selectedIndex,
      'currentCount': _currentCount,
      'target': _target,
      'cycleCount': _cycleCount,
      'todayTotal': _todayTotal,
      'allTimeTotal': _allTimeTotal,
      'hapticEnabled': _hapticEnabled,
      'customPhrases': customOnly,
    });
  }

  void _onTapCounter() {
    _pulseController.forward().then((_) => _pulseController.reverse());

    bool hitMilestone = false;
    setState(() {
      _currentCount++;
      _todayTotal++;
      _allTimeTotal++;

      if (_target > 0 && _currentCount >= _target) {
        _cycleCount++;
        _currentCount = 0;
        hitMilestone = true;
        _justHitMilestone = true;
      } else if (_target == 0 && (_currentCount == 33 || _currentCount % 100 == 0)) {
        hitMilestone = true;
        _justHitMilestone = true;
      } else {
        _justHitMilestone = false;
      }
    });

    if (_hapticEnabled) {
      if (hitMilestone) {
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 90), () {
          HapticFeedback.mediumImpact();
        });
      } else {
        HapticFeedback.lightImpact();
      }
    }

    if (hitMilestone) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _justHitMilestone = false);
      });
    }

    _persistState();
  }

  void _resetCurrent() {
    HapticFeedback.selectionClick();
    setState(() {
      _currentCount = 0;
      _cycleCount = 0;
      _justHitMilestone = false;
    });
    _persistState();
  }

  Future<void> _showAddCustomDhikrDialog() async {
    final s = AppStrings.of(context);
    final ctrl = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          s.azkarAddCustomDhikrTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(
            hintText: s.azkarAddCustomDhikrHint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(ctrl.text.trim()),
            child: Text(s.azkarAddButton),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (added != null && added.isNotEmpty) {
      setState(() {
        if (!_phrases.contains(added)) {
          _phrases.add(added);
        }
        _selectedIndex = _phrases.indexOf(added);
        _currentCount = 0;
        _cycleCount = 0;
      });
      _persistState();
      if (!mounted) return;
      ToatsHelper.show(AppStrings.of(context).azkarCustomDhikrAddedToast);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final success = context.themeColors.success;
    final onBg = context.themeColors.onBackground;

    final activeAccent = _justHitMilestone ? success : primary;
    final progress = _target > 0
        ? (_currentCount / _target).clamp(0.0, 1.0)
        : ((_currentCount % 100) / 100.0);

    return AppScaffold(
      title: s.azkarSmartTasbihTitle,
      usePadding: false,
      actions: [
        IconButton(
          tooltip: _hapticEnabled ? s.azkarDisableHapticTooltip : s.azkarEnableHapticTooltip,
          icon: Icon(
            _hapticEnabled ? Icons.vibration_rounded : Icons.smartphone_rounded,
            color: _hapticEnabled ? primary : onBg.withValues(alpha: 0.45),
          ),
          onPressed: () {
            setState(() => _hapticEnabled = !_hapticEnabled);
            _persistState();
          },
        ),
        IconButton(
          tooltip: s.azkarResetCounterTooltip,
          icon: const Icon(Icons.refresh_rounded),
          onPressed: _resetCurrent,
        ),
      ],
      body: Column(
        children: [
          // Top Daily & All-time Stats Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _statBox(
                    surface: surface,
                    border: border,
                    label: s.azkarTodayTasbihStat,
                    value: _todayTotal.localizedNumber(locale),
                    accent: primary,
                    onBg: onBg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statBox(
                    surface: surface,
                    border: border,
                    label: s.azkarCompletedCyclesStat,
                    value: _cycleCount.localizedNumber(locale),
                    accent: secondary,
                    onBg: onBg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statBox(
                    surface: surface,
                    border: border,
                    label: s.azkarAllTimeTotalStat,
                    value: _allTimeTotal.localizedNumber(locale),
                    accent: success,
                    onBg: onBg,
                  ),
                ),
              ],
            ),
          ),

          // Dhikr Selector Chips + Add Custom
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _phrases.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == _phrases.length) {
                  return ActionChip(
                    avatar: Icon(Icons.add_rounded, size: 17, color: primary),
                    label: Text(
                      s.azkarAddDhikrChip,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: primary),
                    ),
                    onPressed: _showAddCustomDhikrDialog,
                  );
                }
                final selected = index == _selectedIndex;
                return ChoiceChip(
                  selected: selected,
                  selectedColor: primary,
                  backgroundColor: surface,
                  side: BorderSide(color: selected ? primary : border),
                  label: Text(
                    _phrases[index],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : onBg,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedIndex = index;
                      _currentCount = 0;
                      _cycleCount = 0;
                    });
                    _persistState();
                  },
                );
              },
            ),
          ),

          // Active Phrase Banner
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
            child: Column(
              children: [
                Text(
                  _phrases[_selectedIndex],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                    color: onBg,
                  ),
                ),
                if (locale != 'ar' && _selectedIndex < _defaultPhrases.length) ...[
                  const SizedBox(height: 4),
                  Text(
                    _defaultPhraseSubtitle(s, _selectedIndex),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: onBg.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Tactile Giant Circular Counter
          Expanded(
            child: Center(
              child: Semantics(
                button: true,
                label: s.a11yTasbihCounterLabel(
                  _phrases[_selectedIndex],
                  _currentCount.localizedNumber(locale),
                  _target > 0 ? _target.localizedNumber(locale) : '∞',
                ),
                child: GestureDetector(
                  onTap: _onTapCounter,
                child: ScaleTransition(
                  scale: _pulseScale,
                  child: SizedBox(
                    width: 248,
                    height: 248,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer soft halo
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          width: 244,
                          height: 244,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: activeAccent.withValues(alpha: isDark ? 0.1 : 0.06),
                          ),
                        ),
                        // Radial progress arc
                        SizedBox(
                          width: 224,
                          height: 224,
                          child: TweenAnimationBuilder<double>(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            tween: Tween<double>(begin: 0, end: _justHitMilestone ? 1.0 : progress),
                            builder: (context, val, _) => CircularProgressIndicator(
                              value: val,
                              strokeWidth: 9,
                              strokeCap: StrokeCap.round,
                              backgroundColor: border,
                              valueColor: AlwaysStoppedAnimation<Color>(activeAccent),
                            ),
                          ),
                        ),
                        // Inner tactile button surface
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 192,
                          height: 192,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: surface,
                            border: Border.all(
                              color: activeAccent.withValues(alpha: 0.3),
                              width: 1.4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: activeAccent.withValues(alpha: isDark ? 0.25 : 0.14),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 140),
                                transitionBuilder: (child, anim) => ScaleTransition(
                                  scale: anim,
                                  child: child,
                                ),
                                child: Text(
                                  _justHitMilestone
                                      ? '✓'
                                      : _currentCount.localizedNumber(locale),
                                  key: ValueKey<String>(
                                    _justHitMilestone ? 'done' : '$_currentCount',
                                  ),
                                  style: TextStyle(
                                    fontSize: 52,
                                    fontWeight: FontWeight.w800,
                                    color: activeAccent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _target > 0
                                    ? s.azkarOfTarget(_target.localizedNumber(locale))
                                    : s.azkarOpenCount,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: onBg.withValues(alpha: 0.56),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              ),
            ),
          ),

          // Target Selector Bar (33 / 100 / ∞)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  _targetPill(
                    label: s.azkarTargetCountPill(33.localizedNumber(locale)),
                    value: 33,
                    primary: primary,
                    onBg: onBg,
                  ),
                  const SizedBox(width: 6),
                  _targetPill(
                    label: s.azkarTargetCountPill(100.localizedNumber(locale)),
                    value: 100,
                    primary: primary,
                    onBg: onBg,
                  ),
                  const SizedBox(width: 6),
                  _targetPill(
                    label: s.azkarTargetOpenPill,
                    value: 0,
                    primary: primary,
                    onBg: onBg,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _defaultPhraseSubtitle(AppStrings s, int index) {
    switch (index) {
      case 0:
        return s.tasbihPhrase0Subtitle;
      case 1:
        return s.tasbihPhrase1Subtitle;
      case 2:
        return s.tasbihPhrase2Subtitle;
      case 3:
        return s.tasbihPhrase3Subtitle;
      case 4:
        return s.tasbihPhrase4Subtitle;
      case 5:
        return s.tasbihPhrase5Subtitle;
      case 6:
        return s.tasbihPhrase6Subtitle;
      case 7:
        return s.tasbihPhrase7Subtitle;
      default:
        return '';
    }
  }

  Widget _targetPill({
    required String label,
    required int value,
    required Color primary,
    required Color onBg,
  }) {
    final selected = _target == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _target = value;
            _currentCount = 0;
          });
          _persistState();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : onBg.withValues(alpha: 0.72),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statBox({
    required Color surface,
    required Color border,
    required String label,
    required String value,
    required Color accent,
    required Color onBg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: onBg.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}
