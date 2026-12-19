import 'package:equatable/equatable.dart';

class SelectedTafseerIdModel extends Equatable {
  /// Default embedded offline Arabic Tafseer: Tafseer Al-Jalalayn (id = 2, smallest size).
  static const int defaultArabicTafseerId = 2;

  final int arabicId;
  final int englishId;

  const SelectedTafseerIdModel({
    required this.arabicId,
    required this.englishId,
  });
  const SelectedTafseerIdModel.init()
      : arabicId = defaultArabicTafseerId,
        englishId = 0;
  factory SelectedTafseerIdModel.fromJson(Map<String, dynamic> json) {
    final parsedArabic = (json['arabicId'] as int?) ?? 0;
    return SelectedTafseerIdModel(
      arabicId: parsedArabic > 0 ? parsedArabic : defaultArabicTafseerId,
      englishId: (json['englishId'] as int?) ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'arabicId': arabicId,
      'englishId': englishId,
    };
  }

  SelectedTafseerIdModel copyWith({
    int? arabicId,
    int? englishId,
  }) {
    return SelectedTafseerIdModel(
      arabicId: arabicId ?? this.arabicId,
      englishId: englishId ?? this.englishId,
    );
  }

  @override
  List<Object?> get props => [arabicId, englishId];
}
