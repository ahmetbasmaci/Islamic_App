import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';

enum BookmarkCategory {
  general,
  khatmah,
  hifz,
  revision;

  static BookmarkCategory fromStorageKey(String? raw) {
    for (final c in BookmarkCategory.values) {
      if (c.name == raw) return c;
    }
    return BookmarkCategory.general;
  }

  Color color({required bool isDark}) {
    switch (this) {
      case BookmarkCategory.general:
        return isDark ? const Color(0xFF52A882) : const Color(0xFF14533C);
      case BookmarkCategory.khatmah:
        return isDark ? const Color(0xFFCFA95E) : const Color(0xFF9A742E);
      case BookmarkCategory.hifz:
        return isDark ? const Color(0xFF64A6D6) : const Color(0xFF1F6394);
      case BookmarkCategory.revision:
        return isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);
    }
  }

  IconData get icon {
    switch (this) {
      case BookmarkCategory.general:
        return Icons.bookmark_rounded;
      case BookmarkCategory.khatmah:
        return Icons.auto_stories_rounded;
      case BookmarkCategory.hifz:
        return Icons.psychology_alt_rounded;
      case BookmarkCategory.revision:
        return Icons.replay_rounded;
    }
  }

  String localizedLabel(AppStrings s) {
    switch (this) {
      case BookmarkCategory.general:
        return s.bookmarkCategoryGeneral;
      case BookmarkCategory.khatmah:
        return s.bookmarkCategoryKhatmah;
      case BookmarkCategory.hifz:
        return s.bookmarkCategoryHifz;
      case BookmarkCategory.revision:
        return s.bookmarkCategoryRevision;
    }
  }
}

class MarkedPage {
  MarkedPage({
    required this.pageNumber,
    required this.juz,
    required this.surahName,
    required this.isMarked,
    this.category = BookmarkCategory.general,
  });

  int pageNumber;
  int juz;
  String surahName;
  bool isMarked;
  BookmarkCategory category;

  MarkedPage copyWith({
    int? pageNumber,
    int? juz,
    String? surahName,
    bool? isMarked,
    BookmarkCategory? category,
  }) {
    return MarkedPage(
      pageNumber: pageNumber ?? this.pageNumber,
      juz: juz ?? this.juz,
      surahName: surahName ?? this.surahName,
      isMarked: isMarked ?? this.isMarked,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() => {
        'pageNumber': pageNumber,
        'juz': juz,
        'surahName': surahName,
        'isMarked': isMarked,
        'category': category.name,
      };

  factory MarkedPage.fromJson(Map<dynamic, dynamic> json) => MarkedPage(
        pageNumber: json['pageNumber'] as int,
        juz: json['juz'] as int,
        surahName: json['surahName'] as String,
        isMarked: json['isMarked'] as bool,
        category: BookmarkCategory.fromStorageKey(json['category']?.toString()),
      );
}
