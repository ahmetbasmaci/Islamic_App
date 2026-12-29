import 'package:adhan/adhan.dart';
import 'package:equatable/equatable.dart';

/// Curated offline global city entry used for zero-GPS, zero-network prayer
/// time and Qibla calculations.
class OfflineCity extends Equatable {
  final String id;
  final String nameAr;
  final String nameEn;
  final String nameTr;
  final String countryAr;
  final String countryEn;
  final String countryTr;
  final double latitude;
  final double longitude;
  final CalculationMethod recommendedMethod;

  const OfflineCity({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.nameTr,
    required this.countryAr,
    required this.countryEn,
    required this.countryTr,
    required this.latitude,
    required this.longitude,
    required this.recommendedMethod,
  });

  String localizedName(String localeCode) {
    switch (localeCode) {
      case 'en':
        return nameEn;
      case 'tr':
        return nameTr;
      default:
        return nameAr;
    }
  }

  String localizedCountry(String localeCode) {
    switch (localeCode) {
      case 'en':
        return countryEn;
      case 'tr':
        return countryTr;
      default:
        return countryAr;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'nameTr': nameTr,
        'countryAr': countryAr,
        'countryEn': countryEn,
        'countryTr': countryTr,
        'latitude': latitude,
        'longitude': longitude,
        'recommendedMethod': recommendedMethod.name,
      };

  factory OfflineCity.fromJson(Map<dynamic, dynamic> map) {
    final methodName = map['recommendedMethod']?.toString() ?? '';
    final method = CalculationMethod.values.firstWhere(
      (m) => m.name == methodName,
      orElse: () => CalculationMethod.muslim_world_league,
    );
    return OfflineCity(
      id: map['id']?.toString() ?? '',
      nameAr: map['nameAr']?.toString() ?? '',
      nameEn: map['nameEn']?.toString() ?? '',
      nameTr: map['nameTr']?.toString() ?? '',
      countryAr: map['countryAr']?.toString() ?? '',
      countryEn: map['countryEn']?.toString() ?? '',
      countryTr: map['countryTr']?.toString() ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 21.4225,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 39.8262,
      recommendedMethod: method,
    );
  }

  @override
  List<Object?> get props => [id, latitude, longitude];
}

class OfflineCitiesCatalog {
  OfflineCitiesCatalog._();

  static final RegExp _arabicDiacritics = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );

  static String normalizeQuery(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(_arabicDiacritics, '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ş', 's')
        .replaceAll('ç', 'c')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .trim();
  }

  static List<OfflineCity> search(String query) {
    final q = normalizeQuery(query);
    if (q.isEmpty) return cities;
    return cities.where((c) {
      return normalizeQuery(c.nameAr).contains(q) ||
          normalizeQuery(c.nameEn).contains(q) ||
          normalizeQuery(c.nameTr).contains(q) ||
          normalizeQuery(c.countryAr).contains(q) ||
          normalizeQuery(c.countryEn).contains(q) ||
          normalizeQuery(c.countryTr).contains(q);
    }).toList(growable: false);
  }

  static OfflineCity? findById(String id) {
    for (final c in cities) {
      if (c.id == id) return c;
    }
    return null;
  }

  static const List<OfflineCity> cities = [
    // Saudi Arabia & Haramain
    OfflineCity(id: 'makkah', nameAr: 'مكة المكرمة', nameEn: 'Makkah', nameTr: 'Mekke', countryAr: 'السعودية', countryEn: 'Saudi Arabia', countryTr: 'Suudi Arabistan', latitude: 21.4225, longitude: 39.8262, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'madinah', nameAr: 'المدينة المنورة', nameEn: 'Madinah', nameTr: 'Medine', countryAr: 'السعودية', countryEn: 'Saudi Arabia', countryTr: 'Suudi Arabistan', latitude: 24.4672, longitude: 39.6112, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'riyadh', nameAr: 'الرياض', nameEn: 'Riyadh', nameTr: 'Riyad', countryAr: 'السعودية', countryEn: 'Saudi Arabia', countryTr: 'Suudi Arabistan', latitude: 24.7136, longitude: 46.6753, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'jeddah', nameAr: 'جدة', nameEn: 'Jeddah', nameTr: 'Cidde', countryAr: 'السعودية', countryEn: 'Saudi Arabia', countryTr: 'Suudi Arabistan', latitude: 21.4858, longitude: 39.1925, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'dammam', nameAr: 'الدمام', nameEn: 'Dammam', nameTr: 'Dammam', countryAr: 'السعودية', countryEn: 'Saudi Arabia', countryTr: 'Suudi Arabistan', latitude: 26.4207, longitude: 50.0888, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'abha', nameAr: 'أبها', nameEn: 'Abha', nameTr: 'Ebha', countryAr: 'السعودية', countryEn: 'Saudi Arabia', countryTr: 'Suudi Arabistan', latitude: 18.2164, longitude: 42.5053, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'tabuk', nameAr: 'تبوك', nameEn: 'Tabuk', nameTr: 'Tebük', countryAr: 'السعودية', countryEn: 'Saudi Arabia', countryTr: 'Suudi Arabistan', latitude: 28.3835, longitude: 36.5662, recommendedMethod: CalculationMethod.umm_al_qura),

    // Syria & Levant
    OfflineCity(id: 'damascus', nameAr: 'دمشق', nameEn: 'Damascus', nameTr: 'Şam', countryAr: 'سوريا', countryEn: 'Syria', countryTr: 'Suriye', latitude: 33.5138, longitude: 36.2765, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'aleppo', nameAr: 'حلب', nameEn: 'Aleppo', nameTr: 'Halep', countryAr: 'سوريا', countryEn: 'Syria', countryTr: 'Suriye', latitude: 36.2021, longitude: 37.1343, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'homs', nameAr: 'حمص', nameEn: 'Homs', nameTr: 'Humus', countryAr: 'سوريا', countryEn: 'Syria', countryTr: 'Suriye', latitude: 34.7324, longitude: 36.7137, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'hama', nameAr: 'حماة', nameEn: 'Hama', nameTr: 'Hama', countryAr: 'سوريا', countryEn: 'Syria', countryTr: 'Suriye', latitude: 35.1318, longitude: 36.7578, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'latakia', nameAr: 'اللاذقية', nameEn: 'Latakia', nameTr: 'Lazkiye', countryAr: 'سوريا', countryEn: 'Syria', countryTr: 'Suriye', latitude: 35.5317, longitude: 35.7918, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'idlib', nameAr: 'إدلب', nameEn: 'Idlib', nameTr: 'İdlib', countryAr: 'سوريا', countryEn: 'Syria', countryTr: 'Suriye', latitude: 35.9306, longitude: 36.6339, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'amman', nameAr: 'عمّان', nameEn: 'Amman', nameTr: 'Amman', countryAr: 'الأردن', countryEn: 'Jordan', countryTr: 'Ürdün', latitude: 31.9454, longitude: 35.9284, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'irbid', nameAr: 'إربد', nameEn: 'Irbid', nameTr: 'İrbid', countryAr: 'الأردن', countryEn: 'Jordan', countryTr: 'Ürdün', latitude: 32.5568, longitude: 35.8469, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'jerusalem', nameAr: 'القدس', nameEn: 'Jerusalem', nameTr: 'Kudüs', countryAr: 'فلسطين', countryEn: 'Palestine', countryTr: 'Filistin', latitude: 31.7683, longitude: 35.2137, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'gaza', nameAr: 'غزة', nameEn: 'Gaza', nameTr: 'Gazze', countryAr: 'فلسطين', countryEn: 'Palestine', countryTr: 'Filistin', latitude: 31.5017, longitude: 34.4668, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'nablus', nameAr: 'نابلس', nameEn: 'Nablus', nameTr: 'Nablus', countryAr: 'فلسطين', countryEn: 'Palestine', countryTr: 'Filistin', latitude: 32.2211, longitude: 35.2544, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'hebron', nameAr: 'الخليل', nameEn: 'Hebron', nameTr: 'El-Halil', countryAr: 'فلسطين', countryEn: 'Palestine', countryTr: 'Filistin', latitude: 31.5326, longitude: 35.0998, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'beirut', nameAr: 'بيروت', nameEn: 'Beirut', nameTr: 'Beyrut', countryAr: 'لبنان', countryEn: 'Lebanon', countryTr: 'Lübnan', latitude: 33.8938, longitude: 35.5018, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'tripoli_lb', nameAr: 'طرابلس', nameEn: 'Tripoli', nameTr: 'Trablusşam', countryAr: 'لبنان', countryEn: 'Lebanon', countryTr: 'Lübnan', latitude: 34.4367, longitude: 35.8497, recommendedMethod: CalculationMethod.egyptian),

    // Türkiye
    OfflineCity(id: 'istanbul', nameAr: 'إسطنبول', nameEn: 'Istanbul', nameTr: 'İstanbul', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 41.0082, longitude: 28.9784, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'ankara', nameAr: 'أنقرة', nameEn: 'Ankara', nameTr: 'Ankara', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 39.9334, longitude: 32.8597, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'izmir', nameAr: 'إزمير', nameEn: 'Izmir', nameTr: 'İzmir', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 38.4237, longitude: 27.1428, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'bursa', nameAr: 'بورصة', nameEn: 'Bursa', nameTr: 'Bursa', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 40.1826, longitude: 29.0665, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'konya', nameAr: 'قونية', nameEn: 'Konya', nameTr: 'Konya', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 37.8746, longitude: 32.4932, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'gaziantep', nameAr: 'غازي عنتاب', nameEn: 'Gaziantep', nameTr: 'Gaziantep', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 37.0662, longitude: 37.3833, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'mersin', nameAr: 'مرسين', nameEn: 'Mersin', nameTr: 'Mersin', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 36.8121, longitude: 34.6415, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'adana', nameAr: 'أضنة', nameEn: 'Adana', nameTr: 'Adana', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 37.0, longitude: 35.3213, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'antalya', nameAr: 'أنطاليا', nameEn: 'Antalya', nameTr: 'Antalya', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 36.8969, longitude: 30.7133, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'sanliurfa', nameAr: 'شانلي أورفا', nameEn: 'Şanlıurfa', nameTr: 'Şanlıurfa', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 37.1674, longitude: 38.7955, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'kayseri', nameAr: 'قيصرية', nameEn: 'Kayseri', nameTr: 'Kayseri', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 38.7312, longitude: 35.4787, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'trabzon', nameAr: 'طرابزون', nameEn: 'Trabzon', nameTr: 'Trabzon', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 41.0015, longitude: 39.7178, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'diyarbakir', nameAr: 'ديار بكر', nameEn: 'Diyarbakır', nameTr: 'Diyarbakır', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 37.9144, longitude: 40.2306, recommendedMethod: CalculationMethod.turkey),
    OfflineCity(id: 'hatay', nameAr: 'هاتاي (أنطاكيا)', nameEn: 'Hatay', nameTr: 'Hatay', countryAr: 'تركيا', countryEn: 'Türkiye', countryTr: 'Türkiye', latitude: 36.2023, longitude: 36.1613, recommendedMethod: CalculationMethod.turkey),

    // Egypt & Sudan
    OfflineCity(id: 'cairo', nameAr: 'القاهرة', nameEn: 'Cairo', nameTr: 'Kahire', countryAr: 'مصر', countryEn: 'Egypt', countryTr: 'Mısır', latitude: 30.0444, longitude: 31.2357, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'alexandria', nameAr: 'الإسكندرية', nameEn: 'Alexandria', nameTr: 'İskenderiye', countryAr: 'مصر', countryEn: 'Egypt', countryTr: 'Mısır', latitude: 31.2001, longitude: 29.9187, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'giza', nameAr: 'الجيزة', nameEn: 'Giza', nameTr: 'Gize', countryAr: 'مصر', countryEn: 'Egypt', countryTr: 'Mısır', latitude: 30.0131, longitude: 31.2089, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'mansoura', nameAr: 'المنصورة', nameEn: 'Mansoura', nameTr: 'Mansura', countryAr: 'مصر', countryEn: 'Egypt', countryTr: 'Mısır', latitude: 31.0409, longitude: 31.3785, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'tanta', nameAr: 'طنطا', nameEn: 'Tanta', nameTr: 'Tanta', countryAr: 'مصر', countryEn: 'Egypt', countryTr: 'Mısır', latitude: 30.7865, longitude: 31.0004, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'aswan', nameAr: 'أسوان', nameEn: 'Aswan', nameTr: 'Asvan', countryAr: 'مصر', countryEn: 'Egypt', countryTr: 'Mısır', latitude: 24.0889, longitude: 32.8998, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'khartoum', nameAr: 'الخرطوم', nameEn: 'Khartoum', nameTr: 'Hartum', countryAr: 'السودان', countryEn: 'Sudan', countryTr: 'Sudan', latitude: 15.5007, longitude: 32.5599, recommendedMethod: CalculationMethod.egyptian),

    // Gulf & Yemen & Iraq
    OfflineCity(id: 'dubai', nameAr: 'دبي', nameEn: 'Dubai', nameTr: 'Dubai', countryAr: 'الإمارات', countryEn: 'UAE', countryTr: 'BAE', latitude: 25.2048, longitude: 55.2708, recommendedMethod: CalculationMethod.dubai),
    OfflineCity(id: 'abudhabi', nameAr: 'أبوظبي', nameEn: 'Abu Dhabi', nameTr: 'Abu Dabi', countryAr: 'الإمارات', countryEn: 'UAE', countryTr: 'BAE', latitude: 24.4539, longitude: 54.3773, recommendedMethod: CalculationMethod.dubai),
    OfflineCity(id: 'sharjah', nameAr: 'الشارقة', nameEn: 'Sharjah', nameTr: 'Şarika', countryAr: 'الإمارات', countryEn: 'UAE', countryTr: 'BAE', latitude: 25.3463, longitude: 55.4209, recommendedMethod: CalculationMethod.dubai),
    OfflineCity(id: 'doha', nameAr: 'الدوحة', nameEn: 'Doha', nameTr: 'Doha', countryAr: 'قطر', countryEn: 'Qatar', countryTr: 'Katar', latitude: 25.2854, longitude: 51.531, recommendedMethod: CalculationMethod.qatar),
    OfflineCity(id: 'kuwait', nameAr: 'الكويت', nameEn: 'Kuwait City', nameTr: 'Kuveyt', countryAr: 'الكويت', countryEn: 'Kuwait', countryTr: 'Kuveyt', latitude: 29.3759, longitude: 47.9774, recommendedMethod: CalculationMethod.kuwait),
    OfflineCity(id: 'manama', nameAr: 'المنامة', nameEn: 'Manama', nameTr: 'Manama', countryAr: 'البحرين', countryEn: 'Bahrain', countryTr: 'Bahreyn', latitude: 26.2285, longitude: 50.586, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'muscat', nameAr: 'مسقط', nameEn: 'Muscat', nameTr: 'Maskat', countryAr: 'عُمان', countryEn: 'Oman', countryTr: 'Umman', latitude: 23.588, longitude: 58.3829, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'sanaa', nameAr: 'صنعاء', nameEn: 'Sanaa', nameTr: 'Sana', countryAr: 'اليمن', countryEn: 'Yemen', countryTr: 'Yemen', latitude: 15.3694, longitude: 44.191, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'aden', nameAr: 'عدن', nameEn: 'Aden', nameTr: 'Aden', countryAr: 'اليمن', countryEn: 'Yemen', countryTr: 'Yemen', latitude: 12.7855, longitude: 45.0187, recommendedMethod: CalculationMethod.umm_al_qura),
    OfflineCity(id: 'baghdad', nameAr: 'بغداد', nameEn: 'Baghdad', nameTr: 'Bağdat', countryAr: 'العراق', countryEn: 'Iraq', countryTr: 'Irak', latitude: 33.3152, longitude: 44.3661, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'basra', nameAr: 'البصرة', nameEn: 'Basra', nameTr: 'Basra', countryAr: 'العراق', countryEn: 'Iraq', countryTr: 'Irak', latitude: 30.5085, longitude: 47.7804, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'mosul', nameAr: 'الموصل', nameEn: 'Mosul', nameTr: 'Musul', countryAr: 'العراق', countryEn: 'Iraq', countryTr: 'Irak', latitude: 36.335, longitude: 43.1189, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'erbil', nameAr: 'أربيل', nameEn: 'Erbil', nameTr: 'Erbil', countryAr: 'العراق', countryEn: 'Iraq', countryTr: 'Irak', latitude: 36.1911, longitude: 44.0092, recommendedMethod: CalculationMethod.muslim_world_league),

    // North Africa & Maghreb
    OfflineCity(id: 'casablanca', nameAr: 'الدار البيضاء', nameEn: 'Casablanca', nameTr: 'Kazablanka', countryAr: 'المغرب', countryEn: 'Morocco', countryTr: 'Fas', latitude: 33.5731, longitude: -7.5898, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'rabat', nameAr: 'الرباط', nameEn: 'Rabat', nameTr: 'Rabat', countryAr: 'المغرب', countryEn: 'Morocco', countryTr: 'Fas', latitude: 34.0209, longitude: -6.8416, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'fes', nameAr: 'فاس', nameEn: 'Fez', nameTr: 'Fes', countryAr: 'المغرب', countryEn: 'Morocco', countryTr: 'Fas', latitude: 34.0181, longitude: -5.0078, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'marrakech', nameAr: 'مراكش', nameEn: 'Marrakech', nameTr: 'Marakeş', countryAr: 'المغرب', countryEn: 'Morocco', countryTr: 'Fas', latitude: 31.6295, longitude: -7.9811, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'tangier', nameAr: 'طنجة', nameEn: 'Tangier', nameTr: 'Tanca', countryAr: 'المغرب', countryEn: 'Morocco', countryTr: 'Fas', latitude: 35.7595, longitude: -5.834, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'algiers', nameAr: 'الجزائر', nameEn: 'Algiers', nameTr: 'Cezayir', countryAr: 'الجزائر', countryEn: 'Algeria', countryTr: 'Cezayir', latitude: 36.7538, longitude: 3.0588, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'oran', nameAr: 'وهران', nameEn: 'Oran', nameTr: 'Oran', countryAr: 'الجزائر', countryEn: 'Algeria', countryTr: 'Cezayir', latitude: 35.6977, longitude: -0.6308, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'constantine', nameAr: 'قسنطينة', nameEn: 'Constantine', nameTr: 'Konstantin', countryAr: 'الجزائر', countryEn: 'Algeria', countryTr: 'Cezayir', latitude: 36.365, longitude: 6.6147, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'tunis', nameAr: 'تونس', nameEn: 'Tunis', nameTr: 'Tunus', countryAr: 'تونس', countryEn: 'Tunisia', countryTr: 'Tunus', latitude: 36.8065, longitude: 10.1815, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'sfax', nameAr: 'صفاقس', nameEn: 'Sfax', nameTr: 'Sfaks', countryAr: 'تونس', countryEn: 'Tunisia', countryTr: 'Tunus', latitude: 34.7406, longitude: 10.7603, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'tripoli_ly', nameAr: 'طرابلس', nameEn: 'Tripoli', nameTr: 'Trablusgarp', countryAr: 'ليبيا', countryEn: 'Libya', countryTr: 'Libya', latitude: 32.8872, longitude: 13.1913, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'benghazi', nameAr: 'بنغازي', nameEn: 'Benghazi', nameTr: 'Bingazi', countryAr: 'ليبيا', countryEn: 'Libya', countryTr: 'Libya', latitude: 32.1194, longitude: 20.0868, recommendedMethod: CalculationMethod.egyptian),
    OfflineCity(id: 'nouakchott', nameAr: 'نواكشوط', nameEn: 'Nouakchott', nameTr: 'Nuakşot', countryAr: 'موريتانيا', countryEn: 'Mauritania', countryTr: 'Moritanya', latitude: 18.0735, longitude: -15.9582, recommendedMethod: CalculationMethod.muslim_world_league),

    // South & Southeast Asia
    OfflineCity(id: 'karachi', nameAr: 'كراتشي', nameEn: 'Karachi', nameTr: 'Karaçi', countryAr: 'باكستان', countryEn: 'Pakistan', countryTr: 'Pakistan', latitude: 24.8607, longitude: 67.0011, recommendedMethod: CalculationMethod.karachi),
    OfflineCity(id: 'lahore', nameAr: 'لاهور', nameEn: 'Lahore', nameTr: 'Lahor', countryAr: 'باكستان', countryEn: 'Pakistan', countryTr: 'Pakistan', latitude: 31.5204, longitude: 74.3587, recommendedMethod: CalculationMethod.karachi),
    OfflineCity(id: 'islamabad', nameAr: 'إسلام آباد', nameEn: 'Islamabad', nameTr: 'İslamabad', countryAr: 'باكستان', countryEn: 'Pakistan', countryTr: 'Pakistan', latitude: 33.6844, longitude: 73.0479, recommendedMethod: CalculationMethod.karachi),
    OfflineCity(id: 'dhaka', nameAr: 'دكا', nameEn: 'Dhaka', nameTr: 'Dakka', countryAr: 'بنغلاديش', countryEn: 'Bangladesh', countryTr: 'Bangladeş', latitude: 23.8103, longitude: 90.4125, recommendedMethod: CalculationMethod.karachi),
    OfflineCity(id: 'delhi', nameAr: 'دلهي', nameEn: 'New Delhi', nameTr: 'Yeni Delhi', countryAr: 'الهند', countryEn: 'India', countryTr: 'Hindistan', latitude: 28.6139, longitude: 77.209, recommendedMethod: CalculationMethod.karachi),
    OfflineCity(id: 'hyderabad_in', nameAr: 'حيدر آباد', nameEn: 'Hyderabad', nameTr: 'Haydarabad', countryAr: 'الهند', countryEn: 'India', countryTr: 'Hindistan', latitude: 17.385, longitude: 78.4867, recommendedMethod: CalculationMethod.karachi),
    OfflineCity(id: 'jakarta', nameAr: 'جاكرتا', nameEn: 'Jakarta', nameTr: 'Cakarta', countryAr: 'إندونيسيا', countryEn: 'Indonesia', countryTr: 'Endonezya', latitude: -6.2088, longitude: 106.8456, recommendedMethod: CalculationMethod.singapore),
    OfflineCity(id: 'surabaya', nameAr: 'سورابايا', nameEn: 'Surabaya', nameTr: 'Surabaya', countryAr: 'إندونيسيا', countryEn: 'Indonesia', countryTr: 'Endonezya', latitude: -7.2575, longitude: 112.7521, recommendedMethod: CalculationMethod.singapore),
    OfflineCity(id: 'kualalumpur', nameAr: 'كوالالمبور', nameEn: 'Kuala Lumpur', nameTr: 'Kuala Lumpur', countryAr: 'ماليزيا', countryEn: 'Malaysia', countryTr: 'Malezya', latitude: 3.139, longitude: 101.6869, recommendedMethod: CalculationMethod.singapore),
    OfflineCity(id: 'singapore', nameAr: 'سنغافورة', nameEn: 'Singapore', nameTr: 'Singapur', countryAr: 'سنغافورة', countryEn: 'Singapore', countryTr: 'Singapur', latitude: 1.3521, longitude: 103.8198, recommendedMethod: CalculationMethod.singapore),

    // Europe
    OfflineCity(id: 'london', nameAr: 'لندن', nameEn: 'London', nameTr: 'Londra', countryAr: 'بريطانيا', countryEn: 'United Kingdom', countryTr: 'Birleşik Krallık', latitude: 51.5074, longitude: -0.1278, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'birmingham', nameAr: 'برمنغهام', nameEn: 'Birmingham', nameTr: 'Birmingham', countryAr: 'بريطانيا', countryEn: 'United Kingdom', countryTr: 'Birleşik Krallık', latitude: 52.4862, longitude: -1.8904, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'manchester', nameAr: 'مانشستر', nameEn: 'Manchester', nameTr: 'Manchester', countryAr: 'بريطانيا', countryEn: 'United Kingdom', countryTr: 'Birleşik Krallık', latitude: 53.4808, longitude: -2.2426, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'paris', nameAr: 'باريس', nameEn: 'Paris', nameTr: 'Paris', countryAr: 'فرنسا', countryEn: 'France', countryTr: 'Fransa', latitude: 48.8566, longitude: 2.3522, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'marseille', nameAr: 'مرسيليا', nameEn: 'Marseille', nameTr: 'Marsilya', countryAr: 'فرنسا', countryEn: 'France', countryTr: 'Fransa', latitude: 43.2965, longitude: 5.3698, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'lyon', nameAr: 'ليون', nameEn: 'Lyon', nameTr: 'Lyon', countryAr: 'فرنسا', countryEn: 'France', countryTr: 'Fransa', latitude: 45.764, longitude: 4.8357, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'berlin', nameAr: 'برلين', nameEn: 'Berlin', nameTr: 'Berlin', countryAr: 'ألمانيا', countryEn: 'Germany', countryTr: 'Almanya', latitude: 52.52, longitude: 13.405, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'munich', nameAr: 'ميونخ', nameEn: 'Munich', nameTr: 'Münih', countryAr: 'ألمانيا', countryEn: 'Germany', countryTr: 'Almanya', latitude: 48.1351, longitude: 11.582, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'frankfurt', nameAr: 'فرانكفورت', nameEn: 'Frankfurt', nameTr: 'Frankfurt', countryAr: 'ألمانيا', countryEn: 'Germany', countryTr: 'Almanya', latitude: 50.1109, longitude: 8.6821, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'cologne', nameAr: 'كولونيا', nameEn: 'Cologne', nameTr: 'Köln', countryAr: 'ألمانيا', countryEn: 'Germany', countryTr: 'Almanya', latitude: 50.9375, longitude: 6.9603, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'hamburg', nameAr: 'هامبورغ', nameEn: 'Hamburg', nameTr: 'Hamburg', countryAr: 'ألمانيا', countryEn: 'Germany', countryTr: 'Almanya', latitude: 53.5511, longitude: 9.9937, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'amsterdam', nameAr: 'أمستردام', nameEn: 'Amsterdam', nameTr: 'Amsterdam', countryAr: 'هولندا', countryEn: 'Netherlands', countryTr: 'Hollanda', latitude: 52.3676, longitude: 4.9041, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'rotterdam', nameAr: 'روتردام', nameEn: 'Rotterdam', nameTr: 'Rotterdam', countryAr: 'هولندا', countryEn: 'Netherlands', countryTr: 'Hollanda', latitude: 51.9244, longitude: 4.4777, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'brussels', nameAr: 'بروكسل', nameEn: 'Brussels', nameTr: 'Brüksel', countryAr: 'بلجيكا', countryEn: 'Belgium', countryTr: 'Belçika', latitude: 50.8503, longitude: 4.3517, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'vienna', nameAr: 'فيينا', nameEn: 'Vienna', nameTr: 'Viyana', countryAr: 'النمسا', countryEn: 'Austria', countryTr: 'Avusturya', latitude: 48.2082, longitude: 16.3738, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'zurich', nameAr: 'زيورخ', nameEn: 'Zurich', nameTr: 'Zürih', countryAr: 'سويسرا', countryEn: 'Switzerland', countryTr: 'İsviçre', latitude: 47.3769, longitude: 8.5417, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'madrid', nameAr: 'مدريد', nameEn: 'Madrid', nameTr: 'Madrid', countryAr: 'إسبانيا', countryEn: 'Spain', countryTr: 'İspanya', latitude: 40.4168, longitude: -3.7038, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'barcelona', nameAr: 'برشلونة', nameEn: 'Barcelona', nameTr: 'Barselona', countryAr: 'إسبانيا', countryEn: 'Spain', countryTr: 'İspanya', latitude: 41.3874, longitude: 2.1686, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'rome', nameAr: 'روما', nameEn: 'Rome', nameTr: 'Roma', countryAr: 'إيطاليا', countryEn: 'Italy', countryTr: 'İtalya', latitude: 41.9028, longitude: 12.4964, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'milan', nameAr: 'ميلانو', nameEn: 'Milan', nameTr: 'Milano', countryAr: 'إيطاليا', countryEn: 'Italy', countryTr: 'İtalya', latitude: 45.4642, longitude: 9.19, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'stockholm', nameAr: 'ستوكهولم', nameEn: 'Stockholm', nameTr: 'Stockholm', countryAr: 'السويد', countryEn: 'Sweden', countryTr: 'İsveç', latitude: 59.3293, longitude: 18.0686, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'oslo', nameAr: 'أوسلو', nameEn: 'Oslo', nameTr: 'Oslo', countryAr: 'النرويج', countryEn: 'Norway', countryTr: 'Norveç', latitude: 59.9139, longitude: 10.7522, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'copenhagen', nameAr: 'كوبنهاغن', nameEn: 'Copenhagen', nameTr: 'Kopenhag', countryAr: 'الدنمارك', countryEn: 'Denmark', countryTr: 'Danimarka', latitude: 55.6761, longitude: 12.5683, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'sarajevo', nameAr: 'سراييفو', nameEn: 'Sarajevo', nameTr: 'Saraybosna', countryAr: 'البوسنة والهرسك', countryEn: 'Bosnia', countryTr: 'Bosna Hersek', latitude: 43.8563, longitude: 18.4131, recommendedMethod: CalculationMethod.turkey),

    // Americas & Oceania
    OfflineCity(id: 'newyork', nameAr: 'نيويورك', nameEn: 'New York', nameTr: 'New York', countryAr: 'الولايات المتحدة', countryEn: 'USA', countryTr: 'ABD', latitude: 40.7128, longitude: -74.006, recommendedMethod: CalculationMethod.north_america),
    OfflineCity(id: 'chicago', nameAr: 'شيكاغو', nameEn: 'Chicago', nameTr: 'Şikago', countryAr: 'الولايات المتحدة', countryEn: 'USA', countryTr: 'ABD', latitude: 41.8781, longitude: -87.6298, recommendedMethod: CalculationMethod.north_america),
    OfflineCity(id: 'dearborn', nameAr: 'ديربورن (ميشيغان)', nameEn: 'Dearborn, MI', nameTr: 'Dearborn', countryAr: 'الولايات المتحدة', countryEn: 'USA', countryTr: 'ABD', latitude: 42.3223, longitude: -83.1763, recommendedMethod: CalculationMethod.north_america),
    OfflineCity(id: 'houston', nameAr: 'هيوستن', nameEn: 'Houston', nameTr: 'Houston', countryAr: 'الولايات المتحدة', countryEn: 'USA', countryTr: 'ABD', latitude: 29.7604, longitude: -95.3698, recommendedMethod: CalculationMethod.north_america),
    OfflineCity(id: 'losangeles', nameAr: 'لوس أنجلوس', nameEn: 'Los Angeles', nameTr: 'Los Angeles', countryAr: 'الولايات المتحدة', countryEn: 'USA', countryTr: 'ABD', latitude: 34.0522, longitude: -118.2437, recommendedMethod: CalculationMethod.north_america),
    OfflineCity(id: 'toronto', nameAr: 'تورونتو', nameEn: 'Toronto', nameTr: 'Toronto', countryAr: 'كندا', countryEn: 'Canada', countryTr: 'Kanada', latitude: 43.6532, longitude: -79.3832, recommendedMethod: CalculationMethod.north_america),
    OfflineCity(id: 'montreal', nameAr: 'مونتريال', nameEn: 'Montreal', nameTr: 'Montreal', countryAr: 'كندا', countryEn: 'Canada', countryTr: 'Kanada', latitude: 45.5017, longitude: -73.5673, recommendedMethod: CalculationMethod.north_america),
    OfflineCity(id: 'sydney', nameAr: 'سيدني', nameEn: 'Sydney', nameTr: 'Sidney', countryAr: 'أستراليا', countryEn: 'Australia', countryTr: 'Avustralya', latitude: -33.8688, longitude: 151.2093, recommendedMethod: CalculationMethod.muslim_world_league),
    OfflineCity(id: 'melbourne', nameAr: 'ملبورن', nameEn: 'Melbourne', nameTr: 'Melbourne', countryAr: 'أستراليا', countryEn: 'Australia', countryTr: 'Avustralya', latitude: -37.8136, longitude: 144.9631, recommendedMethod: CalculationMethod.muslim_world_league),
  ];
}
