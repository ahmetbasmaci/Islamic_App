import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/mp3quran_timing_service.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';

abstract class IAyahApi {
  String getAyahDownloadUrl(int surahNumber, int ayahNumber, QuranReader quranReader);
  bool hasSingleAyahStreamUrl(QuranReader quranReader);
  String getSingleAyahStreamUrl(int surahNumber, int ayahNumber, QuranReader quranReader);
  String getSurahZipDownloadUrl(int surahNumber, QuranReader quranReader);
  String getSurahStreamUrl(int surahNumber, QuranReader quranReader);
}

class AyahApi implements IAyahApi {
  final String _baseUrl = 'https://everyayah.com/data/';
  late final Map<QuranReader, String> _readersUrls;
  late final Map<QuranReader, String> _surahStreamUrls;

  AyahApi() {
    _readersUrls = {
      QuranReader.yaserAlsalamah: "${_baseUrl}Yaser_Salamah_128kbps/",
      QuranReader.yaserAlsalamahHadr: "${_baseUrl}Yaser_Salamah_128kbps/",
      QuranReader.yaserAldosary: "${_baseUrl}Yasser_Ad-Dussary_128kbps/",
      QuranReader.ibrahimAldosary: "${_baseUrl}warsh/warsh_ibrahim_aldosary_128kbps/",
      QuranReader.aymanSwaid: "${_baseUrl}Ayman_Sowaid_64kbps/",
      QuranReader.alhasri: "${_baseUrl}Husary_Mujawwad_64kbps/",
      QuranReader.almenshawi: "${_baseUrl}Menshawi_16kbps/",
      QuranReader.abdulBased: "${_baseUrl}AbdulSamad_64kbps_QuranExplorer.Com/",
      QuranReader.alafasi: "${_baseUrl}Alafasy_64kbps/",
      QuranReader.abdullahBasfar: "${_baseUrl}Abdullah_Basfar_64kbps/",
      QuranReader.abdullahMatroud: "${_baseUrl}Abdullah_Matroud_128kbps/",
      QuranReader.abuBakrAlshatiri: "${_baseUrl}Abu_Bakr_Ash-Shaatree_64kbps/",
      QuranReader.ahmedAlajamy: "${_baseUrl}Ahmed_ibn_Ali_al-Ajamy_64kbps_QuranExplorer.Com/",
      QuranReader.haniRifai: "${_baseUrl}Hani_Rifai_192kbps/",
      QuranReader.abdullaahAwwaad: "${_baseUrl}Abdullaah_3awwaad_Al-Juhaynee_128kbps/",
      QuranReader.ahmedNeana: "${_baseUrl}Ahmed_Neana_128kbps/",
      QuranReader.warshAbdulBasit: "${_baseUrl}warsh/warsh_Abdul_Basit_128kbps/",
      QuranReader.akramAlALqimy: "${_baseUrl}Akram_AlAlaqimy_128kbps/",
      QuranReader.faresAbbad: "${_baseUrl}Fares_Abbad_64kbps/",
      QuranReader.maherAlmuaqly: "${_baseUrl}Maher_AlMuaiqly_64kbps/",
      QuranReader.nabilRifa3i: "${_baseUrl}Nabil_Rifa3i_48kbps/",
      QuranReader.naserAlqatami: "${_baseUrl}Nasser_Alqatami_128kbps/",
      QuranReader.saoodAlShuraym: "${_baseUrl}Saood_ash-Shuraym_64kbps/",
      QuranReader.mahmoudAliAlBanna: "${_baseUrl}mahmoud_ali_al_banna_32kbps/",
    };

    // Verified millisecond-timed Shu'bah 'an 'Asim streams
    _surahStreamUrls = {
      QuranReader.shubahAlHudhaifi: 'https://cdn.mp3quran.net/audio/ali-hudhaifi/r3/',
      QuranReader.shubahAhmadDeeban: 'https://cdn.mp3quran.net/audio/ahmad-deeban/r2/',
      QuranReader.shubahMuftahAlSaltani: 'https://media.way2quran.com/muftah-al-saltani/shubah-an-asim/',
    };
  }

  @override
  bool hasSingleAyahStreamUrl(QuranReader quranReader) =>
      _readersUrls.containsKey(quranReader);

  @override
  String getSingleAyahStreamUrl(int surahNumber, int ayahNumber, QuranReader quranReader) {
    final String baseUrl = _readersUrls[quranReader] ?? '';
    if (baseUrl.isEmpty) {
      throw Exception('Single-ayah stream url not found for ${quranReader.name}');
    }
    return "$baseUrl${surahNumber.formated3}${ayahNumber.formated3}.mp3";
  }

  @override
  String getAyahDownloadUrl(int surahNumber, int ayahNumber, QuranReader quranReader) {
    if (quranReader.isSurahLevelAudio) {
      return getSurahStreamUrl(surahNumber, quranReader);
    }
    final String baseUrl = _readersUrls[quranReader] ?? '';
    if (baseUrl.isEmpty) {
      throw Exception('Reader url not found in everyayah.com');
    }

    return "$baseUrl${surahNumber.formated3}${ayahNumber.formated3}.mp3";
  }

  @override
  String getSurahStreamUrl(int surahNumber, QuranReader quranReader) {
    final mp3Url = Mp3QuranTimingService.surahMp3Url(quranReader, surahNumber);
    if (mp3Url != null && mp3Url.isNotEmpty) {
      return mp3Url;
    }
    final String baseUrl = _surahStreamUrls[quranReader] ?? '';
    if (baseUrl.isEmpty) {
      throw Exception('Surah stream url not found for ${quranReader.name}');
    }
    return '$baseUrl${surahNumber.formated3}.mp3';
  }

  @override
  String getSurahZipDownloadUrl(int surahNumber, QuranReader quranReader) {
    final String baseUrl = _readersUrls[quranReader] ?? '';
    if (baseUrl.isEmpty) {
      throw Exception('Reader url not found in everyayah.com');
    }

    return "${baseUrl}zips/${surahNumber.formated3}.zip";
  }
}
