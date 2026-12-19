import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/services/device_power_helper.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';

class AppDeveloperPage extends StatefulWidget {
  const AppDeveloperPage({super.key});

  @override
  State<AppDeveloperPage> createState() => _AppDeveloperPageState();
}

class _AppDeveloperPageState extends State<AppDeveloperPage> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _messageCtrl = TextEditingController();
  String _selectedTopic = 'استفسار عام';
  bool _sending = false;

  static const List<String> _topics = [
    'استفسار عام',
    'الإبلاغ عن خطأ',
    'اقتراح ميزة',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSendPressed() async {
    FocusScope.of(context).unfocus();
    final name = _nameCtrl.text.trim();
    final message = _messageCtrl.text.trim();

    if (name.isEmpty) {
      ToatsHelper.showError('يرجى كتابة الاسم أولاً');
      return;
    }
    if (message.isEmpty) {
      ToatsHelper.showError('يرجى كتابة رسالتك أو وصف المشكلة');
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _sending = true);

    final subject = 'زاد المؤمن — $_selectedTopic ($name)';
    final body = '$message\n\n— المرسل: $name\n— التصنيف: $_selectedTopic';

    final opened = await DevicePowerHelper.openEmailComposer(
      to: AppConstants.developerEmail,
      subject: subject,
      body: body,
    );

    if (!mounted) return;
    setState(() => _sending = false);

    if (opened) {
      _messageCtrl.clear();
      ToatsHelper.show('تم فتح تطبيق البريد الإلكتروني لإرسال رسالتك');
    } else {
      ToatsHelper.showError('تعذر العثور على تطبيق بريد إلكتروني على جهازك');
    }
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    return AppScaffold(
      title: 'فريق دعم زاد المؤمن',
      usePadding: false,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          children: [
            AppFadeSlideIn(
              index: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'تواصل مع فريق دعم زاد المؤمن',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: onBg,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'يسعدنا استقبال استفساراتك ومقترحاتك لتحسين التطبيق باستمرار. أرسل لنا استشارتك أو أخبرنا إذا واجهت أي خطأ أثناء الاستخدام وسنعمل على معالجته في أقرب وقت.',
                      style: TextStyle(
                        fontSize: 13.8,
                        height: 1.65,
                        color: onBg.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppFadeSlideIn(
              index: 1,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'نوع الرسالة',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: onBg.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _topics.map((topic) {
                        final selected = topic == _selectedTopic;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedTopic = topic);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? primary
                                  : primary.withValues(alpha: context.isDark ? 0.14 : 0.07),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected ? primary : border,
                              ),
                            ),
                            child: Text(
                              topic,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: selected ? Colors.white : onBg.withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _nameCtrl,
                      maxLength: 50,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'الاسم',
                        hintText: 'اكتب اسمك الكريم',
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _messageCtrl,
                      minLines: 5,
                      maxLines: 10,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        labelText: 'الرسالة',
                        hintText: 'اكتب استشارتك أو تفاصيل المشكلة التي واجهتها...',
                        alignLabelWithHint: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _sending ? null : _onSendPressed,
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          _sending ? 'جارٍ التحويل...' : 'إرسال الرسالة',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'عند الضغط على إرسال سيتم تحويلك تلقائياً إلى تطبيق البريد الإلكتروني لإتمام الإرسال.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.8,
                        color: onBg.withValues(alpha: 0.54),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
