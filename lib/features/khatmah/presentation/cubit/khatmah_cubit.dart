import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/services/app_review_service.dart';
import 'package:zad_almumin/core/services/ios_widget_bridge.dart';

import '../../data/datasources/khatmah_local_data_source.dart';
import '../../domain/entities/khatmah_plan.dart';

part 'khatmah_state.dart';

class KhatmahCubit extends Cubit<KhatmahState> {
  final IKhatmahLocalDataSource _dataSource;
  final AppReviewService? _reviewService;

  KhatmahCubit({
    required IKhatmahLocalDataSource dataSource,
    AppReviewService? reviewService,
  })  : _dataSource = dataSource,
        _reviewService = reviewService,
        super(KhatmahState.initial());

  void loadPlan() {
    emit(state.copyWith(plan: _dataSource.loadPlan()));
  }

  Future<void> startPlan({
    required int dailyPages,
    int startPage = 1,
    DateTime? now,
  }) async {
    final safeDaily = dailyPages.clamp(1, KhatmahPlan.totalMushafPages);
    final safeStart = startPage.clamp(1, KhatmahPlan.totalMushafPages);
    final prev = state.plan;
    final next = KhatmahPlan(
      isActive: true,
      dailyPages: safeDaily,
      startPage: safeStart,
      lastCompletedPage: safeStart > 1 ? safeStart - 1 : 0,
      totalPagesRead: prev.totalPagesRead,
      pagesReadToday: 0,
      lastReadDateKey: prev.lastReadDateKey,
      streakDays: prev.effectiveStreak(now ?? DateTime.now()),
      completedKhatmahs: prev.completedKhatmahs,
      createdAtIso: (now ?? DateTime.now()).toIso8601String(),
    );
    await _dataSource.savePlan(next);
    emit(state.copyWith(plan: next));
    unawaited(
      IosWidgetBridge.syncKhatmahUpdate(
        khatmahPercent: (next.progressPercent * 100).round(),
        khatmahNextPage: next.nextPageToRead,
      ),
    );
  }

  Future<void> startPlanByDays({
    required int targetDays,
    int startPage = 1,
    DateTime? now,
  }) {
    final remaining = (KhatmahPlan.totalMushafPages - startPage + 1)
        .clamp(1, KhatmahPlan.totalMushafPages);
    final safeDays = targetDays.clamp(1, KhatmahPlan.totalMushafPages);
    final daily = (remaining / safeDays).ceil().clamp(1, KhatmahPlan.totalMushafPages);
    return startPlan(dailyPages: daily, startPage: startPage, now: now);
  }

  /// Marks reading progress up to [pageNumber] (or +1 page when omitted).
  Future<void> markPageCompleted(int pageNumber, {DateTime? now}) async {
    final current = state.plan;
    if (!current.isActive) return;

    final currentNow = now ?? DateTime.now();
    final todayKey = KhatmahPlan.dateKeyOf(currentNow);
    final yesterdayKey = KhatmahPlan.dateKeyOf(
      currentNow.subtract(const Duration(days: 1)),
    );
    final targetPage = pageNumber.clamp(1, KhatmahPlan.totalMushafPages);
    final prevDone = current.lastCompletedPage;
    final delta = targetPage > prevDone ? (targetPage - prevDone) : 1;

    final alreadyReadToday = current.lastReadDateKey == todayKey
        ? current.pagesReadToday
        : 0;
    final wasWirdDone = alreadyReadToday >= current.dailyPages;
    final nextReadToday = alreadyReadToday + delta;

    int nextStreak = current.streakDays;
    if (current.lastReadDateKey != todayKey) {
      if (current.lastReadDateKey == yesterdayKey) {
        nextStreak = current.streakDays + 1;
      } else {
        nextStreak = 1;
      }
    } else if (nextStreak <= 0) {
      nextStreak = 1;
    }

    final completedFull = targetPage >= KhatmahPlan.totalMushafPages;
    final next = current.copyWith(
      lastCompletedPage: completedFull ? KhatmahPlan.totalMushafPages : targetPage,
      totalPagesRead: current.totalPagesRead + delta,
      pagesReadToday: nextReadToday,
      lastReadDateKey: todayKey,
      streakDays: nextStreak,
      completedKhatmahs: completedFull
          ? current.completedKhatmahs + 1
          : current.completedKhatmahs,
    );

    await _dataSource.savePlan(next);
    final justFinishedWird = !wasWirdDone && nextReadToday >= current.dailyPages;
    emit(state.copyWith(
      plan: next,
      justCompletedDailyWird: justFinishedWird,
      justCompletedFullKhatmah: completedFull,
    ));
    unawaited(
      IosWidgetBridge.syncKhatmahUpdate(
        khatmahPercent: (next.progressPercent * 100).round(),
        khatmahNextPage: next.nextPageToRead,
      ),
    );

    if (justFinishedWird || completedFull) {
      unawaited(
        _reviewService?.recordMilestone(
              ReviewMilestone.khatmahDailyWird,
              now: currentNow,
            ) ??
            Future<bool>.value(false),
      );
    }
  }

  Future<void> setAutoTrackReading(bool enabled) async {
    final next = state.plan.copyWith(autoTrackReading: enabled);
    await _dataSource.savePlan(next);
    emit(state.copyWith(plan: next));
  }

  /// Automatically advances the Khatmah bookmark when the user dwells on a page
  /// within the active forward window (`nextPageToRead .. nextPageToRead + 5`).
  /// Returns `true` when progress actually advanced.
  Future<bool> autoTrackPageVisited(int pageNumber, {DateTime? now}) async {
    final current = state.plan;
    if (!current.isActive || !current.autoTrackReading) return false;
    final nextExpected = current.nextPageToRead;
    if (pageNumber < nextExpected || pageNumber > nextExpected + 5) {
      return false;
    }
    await markPageCompleted(pageNumber, now: now);
    return true;
  }

  /// Marks today's remaining daily wird pages done in one tap.
  Future<void> completeTodayWird({DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    final rem = state.plan.todayRemainingPages(currentNow);
    final target = (state.plan.lastCompletedPage + (rem > 0 ? rem : 1))
        .clamp(1, KhatmahPlan.totalMushafPages);
    return markPageCompleted(target, now: currentNow);
  }

  Future<void> resetCurrentKhatmah({DateTime? now}) async {
    final prev = state.plan;
    final next = prev.copyWith(
      startPage: 1,
      lastCompletedPage: 0,
      pagesReadToday: 0,
      createdAtIso: (now ?? DateTime.now()).toIso8601String(),
    );
    await _dataSource.savePlan(next);
    emit(state.copyWith(plan: next));
    unawaited(
      IosWidgetBridge.syncKhatmahUpdate(
        khatmahPercent: (next.progressPercent * 100).round(),
        khatmahNextPage: next.nextPageToRead,
      ),
    );
  }

  Future<void> clearPlan() async {
    final next = state.plan.copyWith(isActive: false);
    await _dataSource.savePlan(next);
    emit(state.copyWith(plan: next));
  }

  void acknowledgeCelebration() {
    if (!state.justCompletedDailyWird && !state.justCompletedFullKhatmah) return;
    emit(state.copyWith(
      justCompletedDailyWird: false,
      justCompletedFullKhatmah: false,
    ));
  }
}
