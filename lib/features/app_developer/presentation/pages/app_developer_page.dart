import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zad_almumin/config/local/l10n.dart';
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

enum _SupportTopic {
  generalInquiry,
  bugReport,
  featureSuggestion,
}

class _AppDeveloperPageState extends State<AppDeveloperPage> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _messageCtrl = TextEditingController();
  _SupportTopic _selectedTopic = _SupportTopic.generalInquiry;
  bool _sending = false;

  String _topicLabel(_SupportTopic topic, AppStrings strings) {
    switch (topic) {
      case _SupportTopic.generalInquiry:
        return strings.appSupportTopicGeneral;
      case _SupportTopic.bugReport:
        return strings.appSupportTopicBug;
      case _SupportTopic.featureSuggestion:
        return strings.appSupportTopicFeature;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSendPressed() async {
    FocusScope.of(context).unfocus();
    final strings = AppStrings.of(context);
    final name = _nameCtrl.text.trim();
    final message = _messageCtrl.text.trim();

    if (name.isEmpty) {
      ToatsHelper.showError(strings.appSupportErrorNameRequired);
      return;
    }
    if (message.isEmpty) {
      ToatsHelper.showError(strings.appSupportErrorMessageRequired);
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _sending = true);

    final topicLabel = _topicLabel(_selectedTopic, strings);
    final subject = strings.appSupportEmailSubject(topicLabel, name);
    final body = strings.appSupportEmailBody(message, name, topicLabel);

    final mailtoUri = Uri(
      scheme: 'mailto',
      path: AppConstants.developerEmail,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );

    bool opened = false;
    try {
      opened = await launchUrl(mailtoUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }

    if (!opened) {
      opened = await DevicePowerHelper.openEmailComposer(
        to: AppConstants.developerEmail,
        subject: subject,
        body: body,
      );
    }

    if (!mounted) return;
    setState(() => _sending = false);

    if (opened) {
      _messageCtrl.clear();
      ToatsHelper.show(strings.appSupportEmailOpened);
    } else {
      await _showEmailFallbackDialog(strings);
    }
  }

  Future<void> _showEmailFallbackDialog(AppStrings strings) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(strings.appSupportEmailFallbackTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.appSupportEmailFallbackBody),
            const SizedBox(height: 12),
            SelectableText(
              AppConstants.developerEmail,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: context.themeColors.primary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(strings.cancel),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: AppConstants.developerEmail),
              );
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              ToatsHelper.showSuccess(strings.appSupportEmailCopiedToast);
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(strings.appSupportCopyEmailButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    return AppScaffold(
      title: strings.appSupportTitle,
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
                      strings.appSupportHeading,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: onBg,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.appSupportDescription,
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
                      strings.appSupportMessageType,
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
                      children: _SupportTopic.values.map((topic) {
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
                              _topicLabel(topic, strings),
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
                        labelText: strings.appSupportNameLabel,
                        hintText: strings.appSupportNameHint,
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
                        labelText: strings.appSupportMessageLabel,
                        hintText: strings.appSupportMessageHint,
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
                          _sending ? strings.appSupportSending : strings.appSupportSendButton,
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
                      strings.appSupportEmailNote,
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
