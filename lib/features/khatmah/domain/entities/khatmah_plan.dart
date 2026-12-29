import 'package:equatable/equatable.dart';

class KhatmahPlan extends Equatable {
  static const int totalMushafPages = 604;

  final bool isActive;
  final int dailyPages;
  final int startPage;
  final int lastCompletedPage; // 0 means not started yet
  final int totalPagesRead;
  final int pagesReadToday;
  final String lastReadDateKey; // YYYY-MM-DD
  final int streakDays;
  final int completedKhatmahs;
  final String createdAtIso;
  final bool autoTrackReading;

  const KhatmahPlan({
    required this.isActive,
    required this.dailyPages,
    this.startPage = 1,
    this.lastCompletedPage = 0,
    this.totalPagesRead = 0,
    this.pagesReadToday = 0,
    this.lastReadDateKey = '',
    this.streakDays = 0,
    this.completedKhatmahs = 0,
    this.createdAtIso = '',
    this.autoTrackReading = true,
  });

  factory KhatmahPlan.empty() => const KhatmahPlan(
        isActive: false,
        dailyPages: 20,
      );

  static String dateKeyOf(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  int get nextPageToRead {
    if (lastCompletedPage <= 0) return startPage.clamp(1, totalMushafPages);
    if (lastCompletedPage >= totalMushafPages) return 1;
    return lastCompletedPage + 1;
  }

  int get pagesRemainingInKhatmah {
    if (lastCompletedPage <= 0) {
      return (totalMushafPages - startPage + 1).clamp(0, totalMushafPages);
    }
    return (totalMushafPages - lastCompletedPage).clamp(0, totalMushafPages);
  }

  double get progressPercent {
    final total = (totalMushafPages - startPage + 1).clamp(1, totalMushafPages);
    if (lastCompletedPage < startPage) return 0.0;
    final done = (lastCompletedPage - startPage + 1).clamp(0, total);
    return (done / total).clamp(0.0, 1.0);
  }

  int effectivePagesReadToday(DateTime now) {
    return lastReadDateKey == dateKeyOf(now) ? pagesReadToday : 0;
  }

  int todayRemainingPages(DateTime now) {
    final rem = dailyPages - effectivePagesReadToday(now);
    return rem > 0 ? rem : 0;
  }

  bool isTodayWirdCompleted(DateTime now) => todayRemainingPages(now) == 0;

  int get estimatedDaysLeft {
    if (dailyPages <= 0) return 0;
    return (pagesRemainingInKhatmah / dailyPages).ceil();
  }

  DateTime estimatedFinishDate(DateTime now) {
    return now.add(Duration(days: estimatedDaysLeft));
  }

  int effectiveStreak(DateTime now) {
    if (streakDays <= 0 || lastReadDateKey.isEmpty) return 0;
    final todayKey = dateKeyOf(now);
    final yesterdayKey = dateKeyOf(now.subtract(const Duration(days: 1)));
    if (lastReadDateKey == todayKey || lastReadDateKey == yesterdayKey) {
      return streakDays;
    }
    return 0;
  }

  KhatmahPlan copyWith({
    bool? isActive,
    int? dailyPages,
    int? startPage,
    int? lastCompletedPage,
    int? totalPagesRead,
    int? pagesReadToday,
    String? lastReadDateKey,
    int? streakDays,
    int? completedKhatmahs,
    String? createdAtIso,
    bool? autoTrackReading,
  }) {
    return KhatmahPlan(
      isActive: isActive ?? this.isActive,
      dailyPages: dailyPages ?? this.dailyPages,
      startPage: startPage ?? this.startPage,
      lastCompletedPage: lastCompletedPage ?? this.lastCompletedPage,
      totalPagesRead: totalPagesRead ?? this.totalPagesRead,
      pagesReadToday: pagesReadToday ?? this.pagesReadToday,
      lastReadDateKey: lastReadDateKey ?? this.lastReadDateKey,
      streakDays: streakDays ?? this.streakDays,
      completedKhatmahs: completedKhatmahs ?? this.completedKhatmahs,
      createdAtIso: createdAtIso ?? this.createdAtIso,
      autoTrackReading: autoTrackReading ?? this.autoTrackReading,
    );
  }

  Map<String, dynamic> toJson() => {
        'isActive': isActive,
        'dailyPages': dailyPages,
        'startPage': startPage,
        'lastCompletedPage': lastCompletedPage,
        'totalPagesRead': totalPagesRead,
        'pagesReadToday': pagesReadToday,
        'lastReadDateKey': lastReadDateKey,
        'streakDays': streakDays,
        'completedKhatmahs': completedKhatmahs,
        'createdAtIso': createdAtIso,
        'autoTrackReading': autoTrackReading,
      };

  factory KhatmahPlan.fromJson(Map<String, dynamic> map) {
    return KhatmahPlan(
      isActive: (map['isActive'] as bool?) ?? false,
      dailyPages: ((map['dailyPages'] as num?)?.toInt() ?? 20).clamp(1, totalMushafPages),
      startPage: ((map['startPage'] as num?)?.toInt() ?? 1).clamp(1, totalMushafPages),
      lastCompletedPage:
          ((map['lastCompletedPage'] as num?)?.toInt() ?? 0).clamp(0, totalMushafPages),
      totalPagesRead: (map['totalPagesRead'] as num?)?.toInt() ?? 0,
      pagesReadToday: (map['pagesReadToday'] as num?)?.toInt() ?? 0,
      lastReadDateKey: (map['lastReadDateKey'] as String?) ?? '',
      streakDays: (map['streakDays'] as num?)?.toInt() ?? 0,
      completedKhatmahs: (map['completedKhatmahs'] as num?)?.toInt() ?? 0,
      createdAtIso: (map['createdAtIso'] as String?) ?? '',
      autoTrackReading: (map['autoTrackReading'] as bool?) ?? true,
    );
  }

  @override
  List<Object?> get props => [
        isActive,
        dailyPages,
        startPage,
        lastCompletedPage,
        totalPagesRead,
        pagesReadToday,
        lastReadDateKey,
        streakDays,
        completedKhatmahs,
        createdAtIso,
        autoTrackReading,
      ];
}
