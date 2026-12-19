import 'package:equatable/equatable.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';

class Ayah extends Equatable {
  final int numberInQuran;
  final int number;
  final String text;
  final int juz;
  final int page;
  final bool haveSajda;
  final String surahName;
  final int surahNumber;
  final bool isBasmalah;
  bool isMarked;
  Ayah({
    required this.numberInQuran,
    required this.number,
    required this.text,
    required this.juz,
    required this.page,
    required this.haveSajda,
    required this.surahName,
    required this.surahNumber,
    required this.isBasmalah,
    required this.isMarked,
  });
  Ayah.empty()
      : numberInQuran = 0,
        number = 0,
        text = '',
        juz = 0,
        page = 0,
        haveSajda = false,
        surahName = '',
        surahNumber = 0,
        isBasmalah = false,
        isMarked = false;

  Ayah copyWith({
    int? numberInQuran,
    int? number,
    String? audioUrl,
    String? text,
    int? juz,
    int? page,
    bool? haveSajda,
    String? audioPath,
    String? surahName,
    int? surahNumber,
    bool? isBasmalah,
    bool? isMarked,
  }) {
    return Ayah(
      numberInQuran: numberInQuran ?? this.numberInQuran,
      number: number ?? this.number,
      text: text ?? this.text,
      juz: juz ?? this.juz,
      page: page ?? this.page,
      haveSajda: haveSajda ?? this.haveSajda,
      surahName: surahName ?? this.surahName,
      surahNumber: surahNumber ?? this.surahNumber,
      isBasmalah: isBasmalah ?? this.isBasmalah,
      isMarked: isMarked ?? this.isMarked,
    );
  }

  static bool _parseSajda(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is Map) return true;
    if (raw is num) return raw != 0;
    return false;
  }

  factory Ayah.fromJson(dynamic json) {
    final rawText = (json['text'] ?? '').toString();
    return Ayah(
      numberInQuran: int.tryParse('${json['numberInQuran'] ?? json['number'] ?? 0}') ?? 0,
      number: int.tryParse('${json['numberInSurah'] ?? 0}') ?? 0,
      text: rawText.isBasmalah ? '\n$rawText\n' : rawText,
      juz: int.tryParse('${json['juz'] ?? 0}') ?? 0,
      page: int.tryParse('${json['page'] ?? 1}') ?? 1,
      haveSajda: _parseSajda(json['haveSajda'] ?? json['sajda']),
      surahName: (json['surahName'] ?? json['surah'] ?? '').toString(),
      surahNumber: int.tryParse('${json['surahNumber'] ?? 0}') ?? 0,
      isBasmalah: rawText.isBasmalah,
      isMarked: json['markedAyah'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'numberInQuran': numberInQuran,
        'numberInSurah': number,
        'text': text,
        'juz': juz,
        'page': page,
        'haveSajda': haveSajda,
        'surahName': surahName,
        'surahNumber': surahNumber,
        'isBasmalah': isBasmalah,
        'markedAyah': isMarked,
      };

  @override
  List<Object?> get props => [numberInQuran, surahNumber, number, juz, page];
}
