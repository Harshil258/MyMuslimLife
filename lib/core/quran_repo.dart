import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter/services.dart' show rootBundle;

/// Metadata for a single Surah in the bundled offline Quran index.
class SurahMeta {
  const SurahMeta({
    required this.number,
    required this.arabicName,
    required this.englishName,
    required this.translationName,
    required this.revelationType,
    required this.ayahCount,
    required this.juz,
    required this.page,
  });

  final int number;
  final String arabicName;
  final String englishName;
  final String translationName;
  final String revelationType;
  final int ayahCount;
  final int juz;
  final int page;

  factory SurahMeta.fromJson(Map<String, dynamic> j) => SurahMeta(
    number: j['n'] as int,
    arabicName: j['ar'] as String,
    englishName: j['en'] as String,
    translationName: j['tr'] as String,
    revelationType: j['rev'] as String,
    ayahCount: j['count'] as int,
    juz: j['juz'] as int,
    page: j['page'] as int,
  );
}

/// Loaded offline Quran edition with provenance metadata.
class QuranEdition {
  const QuranEdition({
    required this.lang,
    required this.identifier,
    required this.name,
    required this.translator,
    required this.source,
    required this.sha256Raw,
    required this.surahs,
  });

  final String lang;
  final String identifier;
  final String name;
  final String translator;
  final String source;
  final String sha256Raw;
  final List<List<String>> surahs;

  List<String> ayahsOf(int surahNumber) => surahs[surahNumber - 1];
}

/// Lazy, cached offline loader for the bundled Quran JSON.GZ assets.
/// Never hits the network and never modifies any ayah text.
abstract final class QuranRepository {
  static List<SurahMeta>? _meta;
  static final _editions = <String, QuranEdition>{};

  static const supportedTranslations = <String, String>{
    'none': 'Arabic only',
    'en': 'English · Saheeh Int.',
    'ur': 'اردو · جالندھری',
    'hi': 'हिन्दी · नदवी',
    'bn': 'বাংলা · মুহিউদ্দীন',
  };

  static Future<List<SurahMeta>> loadMeta() async {
    if (_meta != null) return _meta!;
    final raw = await rootBundle.loadString('assets/quran/surahs.json');
    final list = (jsonDecode(raw) as List)
        .map((e) => SurahMeta.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
    _meta = list;
    return list;
  }

  static Future<QuranEdition> loadEdition(String code) async {
    final cached = _editions[code];
    if (cached != null) return cached;
    final byteData = await rootBundle.load('assets/quran/quran_$code.json.gz');
    final compressed = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    final decoded = utf8.decode(gzip.decode(compressed));
    final map = jsonDecode(decoded) as Map<String, dynamic>;
    final surahs = (map['surahs'] as List)
        .map((s) => (s as List).cast<String>())
        .toList(growable: false);
    final edition = QuranEdition(
      lang: map['lang'] as String,
      identifier: map['identifier'] as String,
      name: map['name'] as String,
      translator: map['translator'] as String,
      source: map['source'] as String,
      sha256Raw: map['sha256_raw'] as String,
      surahs: surahs,
    );
    _editions[code] = edition;
    return edition;
  }

  static void clearCache() {
    _meta = null;
    _editions.clear();
  }
}

/// Offline loader for the bundled Hisn al-Muslim chapters.
class AdhkarItem {
  const AdhkarItem({
    required this.id,
    required this.arabic,
    required this.transliteration,
    required this.english,
    required this.repeat,
  });

  final int id;
  final String arabic;
  final String transliteration;
  final String english;
  final int repeat;
}

class AdhkarChapter {
  const AdhkarChapter({
    required this.id,
    required this.title,
    required this.source,
    required this.items,
  });

  final int id;
  final String title;
  final String source;
  final List<AdhkarItem> items;
}

abstract final class AdhkarRepository {
  static List<AdhkarChapter>? _chapters;
  static String collectionName = 'Hisn al-Muslim (Fortress of the Muslim)';
  static String collectionSource =
      'https://www.hisnmuslim.com/api/en/husn_en.json';

  static Future<List<AdhkarChapter>> loadChapters() async {
    if (_chapters != null) return _chapters!;
    final byteData = await rootBundle.load('assets/adhkar/hisn_en.json.gz');
    final compressed = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    final map =
        jsonDecode(utf8.decode(gzip.decode(compressed)))
            as Map<String, dynamic>;
    collectionName = map['collection'] as String? ?? collectionName;
    collectionSource = map['source'] as String? ?? collectionSource;
    final chapters = (map['chapters'] as List)
        .map((raw) {
          final c = raw as Map<String, dynamic>;
          return AdhkarChapter(
            id: c['id'] as int,
            title: c['title'] as String,
            source: c['source'] as String,
            items: (c['items'] as List)
                .map((it) {
                  final m = it as Map<String, dynamic>;
                  return AdhkarItem(
                    id: (m['id'] as int?) ?? 0,
                    arabic: (m['ar'] as String?) ?? '',
                    transliteration: (m['tr'] as String?) ?? '',
                    english: (m['en'] as String?) ?? '',
                    repeat: ((m['repeat'] as int?) ?? 1).clamp(1, 1000),
                  );
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);
    _chapters = chapters;
    return chapters;
  }
}
