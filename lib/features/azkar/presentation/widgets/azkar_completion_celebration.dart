import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';

/// Dignified emerald & gold completion celebration overlay shown when the user
/// finishes all Azkar in a category, then automatically returns to the Azkar list.
class AzkarCompletionCelebration extends StatefulWidget {
  const AzkarCompletionCelebration({
    super.key,
    required this.categoryTitle,
    required this.onFinish,
  });

  final String categoryTitle;
  final VoidCallback onFinish;

  static const List<({String headline, String message})> _phrases = [
    (
      headline: 'ممتاز يا بطل!',
      message: 'أتممت الأذكار كاملةً بفضل الله — تقبّل الله منك وجعلها لك حصناً ونوراً.',
    ),
    (
      headline: 'أحسنت يا بطل!',
      message: 'ألا بذكر الله تطمئن القلوب — الله يتقبّل طاعتك ويحفظك بحفظه.',
    ),
    (
      headline: 'ما شاء الله عليك!',
      message: 'أتممت وردك بنجاح وهمّة عالية — تقبّل الله منك وأدام عليك الذكر.',
    ),
    (
      headline: 'بارك الله فيك!',
      message: 'أتممت الأذكار كلها بنجاح — جعلها الله في ميزان حسناتك وبارك في يومك.',
    ),
    (
      headline: 'رائع جداً يا بطل!',
      message: 'هنيئاً لك هذا الذكر الطيب — تقبّل الله منك ورزقك السكينة والطمأنينة.',
    ),
    (
      headline: 'تقبّل الله منك!',
      message: 'أنجزت أذكارك كاملةً — زادك الله ثباتاً ونوراً وحفظاً في كل حين.',
    ),
  ];

  @override
  State<AzkarCompletionCelebration> createState() => _AzkarCompletionCelebrationState();
}

class _AzkarCompletionCelebrationState extends State<AzkarCompletionCelebration>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _confettiController;
  late final ({String headline, String message}) _selectedPhrase;
  late final List<_SparkleParticle> _particles;
  Timer? _autoBackTimer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();

    final rng = Random();
    _selectedPhrase = AzkarCompletionCelebration._phrases[
        rng.nextInt(AzkarCompletionCelebration._phrases.length)];

    _particles = List.generate(34, (i) {
      final angle = rng.nextDouble() * pi * 2;
      final speed = 0.28 + rng.nextDouble() * 0.72;
      return _SparkleParticle(
        originX: 0.5,
        originY: 0.42,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed - 0.25,
        size: 4.5 + rng.nextDouble() * 6.5,
        rotationSpeed: (rng.nextDouble() - 0.5) * 6,
        isGold: i % 3 == 0,
        isDiamond: i % 2 == 0,
      );
    });

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();

    _autoBackTimer = Timer(const Duration(milliseconds: 3200), _triggerFinish);
  }

  void _triggerFinish() {
    if (_finished || !mounted) return;
    _finished = true;
    _autoBackTimer?.cancel();
    widget.onFinish();
  }

  @override
  void dispose() {
    _autoBackTimer?.cancel();
    _entryController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    final scaleAnim = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutBack,
    );
    final fadeAnim = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _confettiController,
              builder: (context, _) => CustomPaint(
                painter: _CelebrationSparklesPainter(
                  particles: _particles,
                  progress: _confettiController.value,
                  primary: primary,
                  gold: secondary,
                ),
              ),
            ),
          ),
        ),
        Center(
          child: FadeTransition(
            opacity: fadeAnim,
            child: ScaleTransition(
              scale: scaleAnim,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: secondary.withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: context.isDark ? 0.35 : 0.14),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [primary, secondary],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _selectedPhrase.headline,
                      textAlign: TextAlign.center,
                      style: context.theme.textTheme.headlineSmall?.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        'أتممت ${widget.categoryTitle}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _selectedPhrase.message,
                      textAlign: TextAlign.center,
                      style: context.theme.textTheme.bodyLarge?.copyWith(
                        height: 1.65,
                        color: context.themeColors.onBackground.withValues(alpha: 0.88),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _triggerFinish,
                        icon: const Icon(Icons.check_rounded, size: 19),
                        label: const Text('العودة للأذكار'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SparkleParticle {
  const _SparkleParticle({
    required this.originX,
    required this.originY,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotationSpeed,
    required this.isGold,
    required this.isDiamond,
  });

  final double originX;
  final double originY;
  final double vx;
  final double vy;
  final double size;
  final double rotationSpeed;
  final bool isGold;
  final bool isDiamond;
}

class _CelebrationSparklesPainter extends CustomPainter {
  const _CelebrationSparklesPainter({
    required this.particles,
    required this.progress,
    required this.primary,
    required this.gold,
  });

  final List<_SparkleParticle> particles;
  final double progress;
  final Color primary;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    if (fade <= 0) return;

    final t = Curves.easeOutCubic.transform(progress);
    for (final p in particles) {
      final dx = size.width * (p.originX + p.vx * t * 0.65);
      final dy = size.height * (p.originY + p.vy * t * 0.55 + 0.35 * t * t);
      final paint = Paint()
        ..color = (p.isGold ? gold : primary).withValues(alpha: fade * 0.9)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.rotationSpeed * progress * pi);
      if (p.isDiamond) {
        final r = p.size / 2;
        final path = Path()
          ..moveTo(0, -r)
          ..lineTo(r * 0.85, 0)
          ..lineTo(0, r)
          ..lineTo(-r * 0.85, 0)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        canvas.drawCircle(Offset.zero, p.size * 0.42, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationSparklesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
