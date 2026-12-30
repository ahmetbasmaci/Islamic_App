import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';

enum TadabburTag {
  reflection,
  action,
  memorization,
  qiraatBenefit;

  static TadabburTag fromStorage(String? raw) {
    for (final t in TadabburTag.values) {
      if (t.name == raw) return t;
    }
    return TadabburTag.reflection;
  }

  String localizedLabel(AppStrings s) {
    switch (this) {
      case TadabburTag.reflection:
        return s.tadabburTagReflection;
      case TadabburTag.action:
        return s.tadabburTagAction;
      case TadabburTag.memorization:
        return s.tadabburTagMemorization;
      case TadabburTag.qiraatBenefit:
        return s.tadabburTagQiraat;
    }
  }

  IconData get icon {
    switch (this) {
      case TadabburTag.reflection:
        return Icons.auto_awesome_outlined;
      case TadabburTag.action:
        return Icons.task_alt_rounded;
      case TadabburTag.memorization:
        return Icons.psychology_alt_outlined;
      case TadabburTag.qiraatBenefit:
        return Icons.compare_arrows_rounded;
    }
  }

  Color accentColor({required bool isDark}) {
    switch (this) {
      case TadabburTag.reflection:
        return isDark ? const Color(0xFF66BB9A) : const Color(0xFF146348);
      case TadabburTag.action:
        return isDark ? const Color(0xFF81B9FF) : const Color(0xFF1B5E9E);
      case TadabburTag.memorization:
        return isDark ? const Color(0xFFFFC166) : const Color(0xFFB36B00);
      case TadabburTag.qiraatBenefit:
        return isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    }
  }
}

class TadabburNote extends Equatable {
  final int? id;
  final int surahNumber;
  final int ayahNumber;
  final int pageNumber;
  final String surahName;
  final String ayahText;
  final String noteText;
  final TadabburTag tag;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TadabburNote({
    this.id,
    required this.surahNumber,
    required this.ayahNumber,
    required this.pageNumber,
    required this.surahName,
    required this.ayahText,
    required this.noteText,
    required this.tag,
    required this.createdAt,
    required this.updatedAt,
  });

  String get ayahKey => '$surahNumber:$ayahNumber';

  TadabburNote copyWith({
    int? id,
    int? surahNumber,
    int? ayahNumber,
    int? pageNumber,
    String? surahName,
    String? ayahText,
    String? noteText,
    TadabburTag? tag,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TadabburNote(
      id: id ?? this.id,
      surahNumber: surahNumber ?? this.surahNumber,
      ayahNumber: ayahNumber ?? this.ayahNumber,
      pageNumber: pageNumber ?? this.pageNumber,
      surahName: surahName ?? this.surahName,
      ayahText: ayahText ?? this.ayahText,
      noteText: noteText ?? this.noteText,
      tag: tag ?? this.tag,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'surah_number': surahNumber,
      'ayah_number': ayahNumber,
      'page_number': pageNumber,
      'surah_name': surahName,
      'ayah_text': ayahText,
      'note_text': noteText,
      'tag': tag.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory TadabburNote.fromMap(Map<String, dynamic> map) {
    final created = DateTime.tryParse(map['created_at']?.toString() ?? '') ??
        DateTime.now();
    final updated = DateTime.tryParse(map['updated_at']?.toString() ?? '') ??
        created;
    return TadabburNote(
      id: (map['id'] as num?)?.toInt(),
      surahNumber: (map['surah_number'] as num?)?.toInt() ?? 1,
      ayahNumber: (map['ayah_number'] as num?)?.toInt() ?? 1,
      pageNumber: (map['page_number'] as num?)?.toInt() ?? 1,
      surahName: map['surah_name']?.toString() ?? '',
      ayahText: map['ayah_text']?.toString() ?? '',
      noteText: map['note_text']?.toString() ?? '',
      tag: TadabburTag.fromStorage(map['tag']?.toString()),
      createdAt: created,
      updatedAt: updated,
    );
  }

  @override
  List<Object?> get props => [
        id,
        surahNumber,
        ayahNumber,
        pageNumber,
        surahName,
        ayahText,
        noteText,
        tag,
        createdAt,
        updatedAt,
      ];
}
