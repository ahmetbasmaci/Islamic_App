import 'dart:async';

import 'package:in_app_review/in_app_review.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';

enum ReviewMilestone {
  khatmahDailyWird,
  azkarCategoryCompleted,
  quranQuizMilestone,
  mushafReadingSession,
}

/// Smart milestone-based in-app review manager (Google Play & App Store native dialog).
/// Respects user peace: triggers only after >= 3 genuine positive milestones,
/// capped at 2 total prompts with >= 60 days cooldown between prompts.
class AppReviewService {
  AppReviewService({
    required ILocalStorage localStorage,
    InAppReview? inAppReview,
  })  : _localStorage = localStorage,
        _inAppReview = inAppReview ?? InAppReview.instance;

  static const int minMilestonesBeforePrompt = 3;
  static const int maxPromptsLifetime = 2;
  static const int cooldownDays = 60;
  static const String iosAppStoreId = '6851838324';

  final ILocalStorage _localStorage;
  final InAppReview _inAppReview;

  Map<String, dynamic> _readData() {
    final raw = _localStorage.read<Map<dynamic, dynamic>>(AppStorageKeys.reviewTracking);
    if (raw == null) return <String, dynamic>{};
    return Map<String, dynamic>.from(raw);
  }

  Future<void> _saveData(Map<String, dynamic> data) async {
    await _localStorage.write(AppStorageKeys.reviewTracking, data);
  }

  Future<bool> recordMilestone(ReviewMilestone milestone, {DateTime? now}) async {
    final currentNow = now ?? DateTime.now();
    final data = _readData();
    final count = ((data['milestoneCount'] as num?)?.toInt() ?? 0) + 1;
    final promptCount = (data['promptCount'] as num?)?.toInt() ?? 0;
    final lastPromptMs = (data['lastPromptMs'] as num?)?.toInt() ?? 0;

    data['milestoneCount'] = count;
    data['lastMilestone'] = milestone.name;
    await _saveData(data);

    if (!shouldPrompt(
      milestoneCount: count,
      promptCount: promptCount,
      lastPromptMs: lastPromptMs,
      now: currentNow,
    )) {
      return false;
    }

    try {
      final available = await _inAppReview.isAvailable();
      if (!available) return false;
      data['promptCount'] = promptCount + 1;
      data['lastPromptMs'] = currentNow.millisecondsSinceEpoch;
      await _saveData(data);
      unawaited(_inAppReview.requestReview());
      return true;
    } catch (_) {
      return false;
    }
  }

  bool shouldPrompt({
    required int milestoneCount,
    required int promptCount,
    required int lastPromptMs,
    required DateTime now,
  }) {
    if (milestoneCount < minMilestonesBeforePrompt) return false;
    if (promptCount >= maxPromptsLifetime) return false;
    if (lastPromptMs <= 0) return true;
    final lastDate = DateTime.fromMillisecondsSinceEpoch(lastPromptMs);
    return now.difference(lastDate).inDays >= cooldownDays;
  }

  Future<void> openStoreListing() async {
    try {
      await _inAppReview.openStoreListing(appStoreId: iosAppStoreId);
    } catch (_) {}
  }
}
