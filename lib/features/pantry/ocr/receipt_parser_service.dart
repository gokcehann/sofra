import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../data/ingredient_catalog.dart';

class ParsedReceiptItem {
  const ParsedReceiptItem({
    required this.ingredientKey,
    required this.name,
    required this.category,
    required this.storageLocation,
    required this.isBasic,
    required this.isCatalogMatched,
    required this.rawLine,
  });

  final String ingredientKey;
  final String name;
  final String category;
  final String storageLocation;
  final bool isBasic;
  final bool isCatalogMatched;
  final String rawLine;
}

class _AliasFoodEntry {
  const _AliasFoodEntry({
    required this.item,
    required this.aliases,
  });

  final CatalogIngredient item;
  final List<String> aliases;
}

/// Handles on-device OCR via Google ML Kit and parses Turkish market receipts
/// into clean, normalized pantry ingredient suggestions while filtering out
/// address, invoice, tax, payment, and non-food noise.
abstract final class ReceiptParserService {
  static const String sampleReceiptText = '''
A101 YENİ MAĞAZACILIK A.Ş.
FIRTINA MAH ATATÜRK CAD NO:12
ARDEŞEN / RİZE
E-ARŞİV FATURA NO: AEA20260000184
TARİH: 14.10.2026  SAAT: 18:42
--------------------------------
SALKIM DOMATES KG       %1  *44,90
KÜLTÜR MANTARI 200G     %1  *39,50
TAM YAĞLI SÜT 1L        %1  *34,90
TAVUK GÖĞSÜ FİLETO      %1 *119,00
KIRMIZI MERCİMEK 1KG    %1  *48,50
ŞEKERLİ VANİLİN 5Lİ     %1  *14,50
HAMUR KAB. TOZU 5Lİ     %1  *14,50
LAVAŞ EKMEĞİ 8Lİ        %1  *39,00
YUMURTA 30 LU           %1 *135,00
ALIŞVERİŞ POŞETİ        %20  *0,25
TEMİZLİK BEZİ 3LÜ       %20 *49,90
--------------------------------
ARA TOPLAM                 538,85
KDV DAHİL                   12,40
GENEL TOPLAM               538,85
KREDİ KARTI                538,85
TEŞEKKÜR EDERİZ İYİ GÜNLER
''';

  /// Substring noise keywords (multi-char words safe for `.contains()`).
  static const List<String> _noiseSubstrings = [
    'mahalle',
    'cadde',
    'sokak',
    'bulvar',
    'daire',
    'ilce',
    'posta',
    'fatura',
    'e-fatura',
    'efatura',
    'arsiv',
    'belge',
    'seri',
    'fis no',
    'tarih',
    'saat',
    'mersis',
    'vergi',
    'vkn',
    'tckn',
    'www',
    'http',
    'https',
    'market',
    'sube',
    'subesi',
    'kasier',
    'kasiyer',
    'slip',
    'banka',
    'bakiye',
    'tutar',
    'odeme',
    'nakit',
    'kart',
    'kdv',
    'topkdv',
    'toplam',
    'ara toplam',
    'genel toplam',
    'para ustu',
    'tesekkur',
    'iyi gunler',
    'z raporu',
    'onay kodu',
    'referans',
    'magaza',
    'migros',
    'a101',
    'carrefour',
    'bim birlesik',
    'sok market',
    'ticaret',
    'sanayi',
    'anonim',
    'limited',
    'sirket',
    'musteri',
    'indirim',
    'kampanya',
    'iade',
    'degisim',
    'imza',
    'terminal',
    'isyeri',
    'taksit',
    'iban',
    'mali deger',
    'bilgi fisi',
    'poset',
    'temizlik',
    'deterjan',
    'sabun',
    'sampuan',
    'pecete',
    'tuvalet',
    'havlu kagit',
    'bulasik',
    'camasir',
    'cop torbasi',
    'islak mendil',
    'dahil',
    'oahil',
    'koyu',
    'mevkii',
    'belde',
    'sehitlik',
    'birim fiyat',
    'kasa',
    'merkez',
  ];

  /// Short noise tokens checked strictly on word boundaries so real food words
  /// (e.g., `nohut`, `limon`, `patates`) are never accidentally excluded.
  static const Set<String> _noiseTokens = {
    'mah',
    'cad',
    'sok',
    'sk',
    'blv',
    'no',
    'apt',
    'kat',
    'il',
    'tel',
    'gsm',
    'fax',
    'pos',
    'ref',
    'vd',
    'as',
    'ltd',
    'sti',
    'tic',
    'san',
    'eku',
    'fis',
    'kdv',
    'kov',
    'koy',
    'tl',
    'try',
    'usd',
    'eur',
  };

  /// Turkish province names (ASCII-folded) to reject address lines like "Ardeşen Rize".
  static const Set<String> _turkishProvinces = {
    'adana', 'adiyaman', 'afyon', 'afyonkarahisar', 'agri', 'aksaray',
    'amasya', 'ankara', 'antalya', 'ardahan', 'artvin', 'aydin',
    'balikesir', 'bartin', 'batman', 'bayburt', 'bilecik', 'bingol',
    'bitlis', 'bolu', 'burdur', 'bursa', 'canakkale', 'cankiri',
    'corum', 'denizli', 'diyarbakir', 'duzce', 'edirne', 'elazig',
    'erzincan', 'erzurum', 'eskisehir', 'gaziantep', 'giresun', 'gumushane',
    'hakkari', 'hatay', 'igdir', 'isparta', 'istanbul', 'izmir',
    'kahramanmaras', 'karabuk', 'karaman', 'kars', 'kastamonu', 'kayseri',
    'kilis', 'kirikkale', 'kirklareli', 'kirsehir', 'kocaeli', 'konya',
    'kutahya', 'malatya', 'manisa', 'mardin', 'mersin', 'mugla',
    'mus', 'nevsehir', 'nigde', 'ordu', 'osmaniye', 'rize',
    'sakarya', 'samsun', 'sanliurfa', 'siirt', 'sinop', 'sirnak',
    'sivas', 'tekirdag', 'tokat', 'trabzon', 'tunceli', 'usak',
    'van', 'yalova', 'yozgat', 'zonguldak',
  };

  /// Priority alias entries for common Turkish market receipt items and
  /// receipt abbreviations (checked BEFORE generic `seker` / `un` / `ekmek`
  /// so "Şekerli Vanilin" matches Vanilin instead of Toz Şeker, and
  /// "Hamur Kab. Tozu" matches Kabartma Tozu).
  static const List<_AliasFoodEntry> _priorityAliasFoodCatalog = [
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'vanilin',
        name: 'Şekerli Vanilin',
        category: 'Temel Malzemeler',
        defaultStorage: 'Kiler',
      ),
      aliases: ['sekerli_vanilin', 'vanilin', 'vanilya'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'kabartma_tozu',
        name: 'Hamur Kabartma Tozu',
        category: 'Temel Malzemeler',
        defaultStorage: 'Kiler',
      ),
      aliases: ['kabartma_tozu', 'hamur_kabartma', 'hamur_kab', 'kab_tozu', 'kabartma'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'lavas',
        name: 'Lavaş Ekmeği',
        category: 'Bakliyat & Tahıl',
        defaultStorage: 'Kiler',
      ),
      aliases: ['lavas', 'tortilla', 'durum_ekmegi'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'yufka',
        name: 'Yufka',
        category: 'Bakliyat & Tahıl',
        defaultStorage: 'Buzdolabı',
      ),
      aliases: ['yufka', 'milfoy'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'ekmek',
        name: 'Ekmek',
        category: 'Bakliyat & Tahıl',
        defaultStorage: 'Kiler',
      ),
      aliases: ['ekmek', 'tost_ekmegi', 'tam_bugday_ekmek', 'somun'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'maya',
        name: 'Kuru Maya',
        category: 'Temel Malzemeler',
        defaultStorage: 'Kiler',
      ),
      aliases: ['instant_maya', 'kuru_maya', 'yas_maya', 'maya'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'kakao',
        name: 'Kakao',
        category: 'Temel Malzemeler',
        defaultStorage: 'Kiler',
      ),
      aliases: ['kakao'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'nisasta',
        name: 'Nişasta',
        category: 'Temel Malzemeler',
        defaultStorage: 'Kiler',
      ),
      aliases: ['misir_nisastasi', 'bugday_nisastasi', 'nisasta'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'aycicek_yagi',
        name: 'Ayçiçek Yağı',
        category: 'Temel Malzemeler',
        defaultStorage: 'Temel Malzeme',
        isBasic: true,
      ),
      aliases: ['aycicek_yagi', 'aycicek', 'sivi_yag'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'biber_salcasi',
        name: 'Biber Salçası',
        category: 'Temel Malzemeler',
        defaultStorage: 'Temel Malzeme',
        isBasic: true,
      ),
      aliases: ['biber_salcasi'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'salatalik',
        name: 'Salatalık',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['salatalik', 'hiyar'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'marul',
        name: 'Marul',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['marul', 'kivircik', 'iceberg', 'roka'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'patlican',
        name: 'Patlıcan',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['patlican'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'brokoli',
        name: 'Brokoli',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['brokoli', 'karnabahar'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'pirasa',
        name: 'Pırasa',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['pirasa'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'elma',
        name: 'Elma',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['elma'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'armut',
        name: 'Armut',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['armut'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'portakal',
        name: 'Portakal',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['portakal', 'mandalina'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'cilek',
        name: 'Çilek',
        category: 'Sebze & Meyve',
        defaultStorage: 'Sebzelik',
      ),
      aliases: ['cilek'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'zeytin',
        name: 'Zeytin',
        category: 'Kahvaltılık & Süt',
        defaultStorage: 'Buzdolabı',
      ),
      aliases: ['siyah_zeytin', 'yesil_zeytin', 'zeytin'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'ayran',
        name: 'Ayran',
        category: 'Kahvaltılık & Süt',
        defaultStorage: 'Buzdolabı',
      ),
      aliases: ['ayran'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'kefir',
        name: 'Kefir',
        category: 'Kahvaltılık & Süt',
        defaultStorage: 'Buzdolabı',
      ),
      aliases: ['kefir'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'krem_peynir',
        name: 'Krem Peynir',
        category: 'Kahvaltılık & Süt',
        defaultStorage: 'Şarküteri',
      ),
      aliases: ['krem_peynir', 'ucgen_peynir', 'surulebilir_peynir'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'lor_peyniri',
        name: 'Lor Peyniri',
        category: 'Kahvaltılık & Süt',
        defaultStorage: 'Şarküteri',
      ),
      aliases: ['lor_peyniri', 'lor'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'sucuk',
        name: 'Sucuk',
        category: 'Et & Protein',
        defaultStorage: 'Şarküteri',
      ),
      aliases: ['sucuk'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'salam',
        name: 'Salam',
        category: 'Et & Protein',
        defaultStorage: 'Şarküteri',
      ),
      aliases: ['salam', 'sosis'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'ton_baligi',
        name: 'Ton Balığı',
        category: 'Et & Protein',
        defaultStorage: 'Kiler',
      ),
      aliases: ['ton_baligi', 'ton_balik'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'fasulye',
        name: 'Kuru Fasulye',
        category: 'Bakliyat & Tahıl',
        defaultStorage: 'Kuru Bakliyat Dolabı',
      ),
      aliases: ['kuru_fasulye', 'fasulye', 'barbunya'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'sehriye',
        name: 'Şehriye',
        category: 'Bakliyat & Tahıl',
        defaultStorage: 'Kuru Bakliyat Dolabı',
      ),
      aliases: ['arpa_sehriye', 'tel_sehriye', 'sehriye', 'eriste'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'ketcap',
        name: 'Ketçap',
        category: 'Sos & Baharat',
        defaultStorage: 'Buzdolabı',
      ),
      aliases: ['ketcap', 'mayonez', 'hardal'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'tahin',
        name: 'Tahin',
        category: 'Kahvaltılık & Süt',
        defaultStorage: 'Kiler',
      ),
      aliases: ['tahin', 'helva', 'recel'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'cay',
        name: 'Çay',
        category: 'Genel',
        defaultStorage: 'Kiler',
      ),
      aliases: ['siyah_cay', 'demlik_cay', 'cay'],
    ),
    _AliasFoodEntry(
      item: CatalogIngredient(
        ingredientKey: 'kahve',
        name: 'Kahve',
        category: 'Genel',
        defaultStorage: 'Kiler',
      ),
      aliases: ['turk_kahvesi', 'filtre_kahve', 'kahve'],
    ),
  ];

  /// Extracts text from a local image file using ML Kit Latin TextRecognizer
  /// and guarantees `recognizer.close()` is always called.
  static Future<String> extractTextFromImagePath(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognizedText = await recognizer.processImage(inputImage);
      return recognizedText.text;
    } finally {
      await recognizer.close();
    }
  }

  /// Parses raw OCR or pasted receipt text into deduplicated kitchen items,
  /// prioritizing catalog-matched ingredients at the top.
  static List<ParsedReceiptItem> parseReceiptText(String rawText) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final matchedResults = <ParsedReceiptItem>[];
    final otherResults = <ParsedReceiptItem>[];
    final seenKeys = <String>{};

    final primaryCatalog = List<CatalogIngredient>.from(IngredientCatalog.items)
      ..sort((a, b) => b.name.length.compareTo(a.name.length));

    for (final rawLine in lines) {
      if (_isNoiseLine(rawLine)) continue;

      final cleanedName = _cleanProductLine(rawLine);
      if (cleanedName.length < 3) continue;

      final words = cleanedName
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();
      if (words.isEmpty) continue;

      // Reject abbreviation-only fragments like "N Ae" or "A S"
      final hasMeaningfulWord = words.any((w) => w.length >= 3);
      if (!hasMeaningfulWord) continue;

      final normalizedLine = IngredientCatalog.normalizeKey(cleanedName);
      if (normalizedLine.length < 3) continue;

      // 1. Check specific multi-word/alias market items first (e.g. "sekerli vanilin"
      //    before generic "seker", "hamur kab. tozu" before generic terms, "lavas").
      final aliasMatch = _matchAliasCatalog(normalizedLine);
      if (aliasMatch != null) {
        if (seenKeys.add(aliasMatch.ingredientKey)) {
          matchedResults.add(
            ParsedReceiptItem(
              ingredientKey: aliasMatch.ingredientKey,
              name: aliasMatch.name,
              category: aliasMatch.category,
              storageLocation: aliasMatch.defaultStorage,
              isBasic: aliasMatch.isBasic,
              isCatalogMatched: true,
              rawLine: rawLine,
            ),
          );
        }
        continue;
      }

      // 2. Match against primary recipe catalog (token + 1-edit fuzzy)
      final catalogMatch = _matchCatalog(normalizedLine, primaryCatalog);
      if (catalogMatch != null) {
        if (seenKeys.add(catalogMatch.ingredientKey)) {
          matchedResults.add(
            ParsedReceiptItem(
              ingredientKey: catalogMatch.ingredientKey,
              name: catalogMatch.name,
              category: catalogMatch.category,
              storageLocation: catalogMatch.defaultStorage,
              isBasic: catalogMatch.isBasic,
              isCatalogMatched: true,
              rawLine: rawLine,
            ),
          );
        }
        continue;
      }

      // 3. For non-catalog lines, keep only plausible short grocery item names
      // (1-3 words, no province/address words, no excessive abbreviations).
      if (words.length > 3) continue;
      if (words.every((w) => w.length <= 2)) continue;
      final foldedTokens =
          words.map((w) => _foldTurkish(w).toLowerCase()).toSet();
      if (foldedTokens.any(_turkishProvinces.contains)) continue;
      if (foldedTokens.any(_noiseTokens.contains)) continue;

      final lettersOnly = cleanedName.replaceAll(
        RegExp(r'[^a-zA-ZçÇğĞıİöÖşŞüÜ]'),
        '',
      );
      if (lettersOnly.length < 4) continue;

      if (seenKeys.add(normalizedLine)) {
        otherResults.add(
          ParsedReceiptItem(
            ingredientKey: normalizedLine,
            name: _toTitleCase(cleanedName),
            category: 'Genel',
            storageLocation: 'Kiler',
            isBasic: false,
            isCatalogMatched: false,
            rawLine: rawLine,
          ),
        );
      }
    }

    return [...matchedResults, ...otherResults];
  }

  static bool _isNoiseLine(String rawLine) {
    final folded = _foldTurkish(rawLine).toLowerCase();

    if (RegExp(r'^[\d\s\.,:\-\/\*\+%₺]+$').hasMatch(rawLine)) {
      return true;
    }
    if (RegExp(r'\b\d{8,14}\b').hasMatch(rawLine)) {
      return true;
    }
    if (RegExp(r'\b\d{2}[./-]\d{2}[./-]\d{2,4}\b').hasMatch(rawLine)) {
      return true;
    }
    if (RegExp(r'\bno\s*[:.]?\s*\d+', caseSensitive: false).hasMatch(folded)) {
      return true;
    }

    for (final kw in _noiseSubstrings) {
      if (folded.contains(kw)) return true;
    }

    final tokens = folded
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toSet();

    for (final tok in _noiseTokens) {
      if (tokens.contains(tok)) return true;
    }

    if (tokens.any(_turkishProvinces.contains)) {
      return true;
    }

    return false;
  }

  static String _cleanProductLine(String rawLine) {
    var text = rawLine;

    // Remove VAT tokens like %1, %8, %10, %20, KDV
    text = text.replaceAll(RegExp(r'%\s*\d{1,2}'), ' ');
    text = text.replaceAll(RegExp(r'\bkdv\b', caseSensitive: false), ' ');

    // Remove price tokens like *44,90, 119.00 TL, ₺32,50
    text = text.replaceAll(
      RegExp(r'[\*₺]?\s*\d+[.,]\d{2}\s*(tl|₺)?', caseSensitive: false),
      ' ',
    );
    text = text.replaceAll(RegExp(r'[\*#₺%]'), ' ');

    // Remove standalone quantities/units like 200G, 1KG, 1L, 500ML, 30 LU, 5Lİ, 2 ADET
    text = text.replaceAll(
      RegExp(
        r'\b\d+([.,]\d+)?\s*(kg|gr|g|ml|lt|l|adet|ad|pkt|paket|demet|bag|lu|lü|li|lı)\b',
        caseSensitive: false,
      ),
      ' ',
    );
    text = text.replaceAll(
      RegExp(r'\b(kg|gr|ml|lt|adet|demet|tl|lu|lü|li|lı)\b', caseSensitive: false),
      ' ',
    );
    text = text.replaceAll(RegExp(r'\bx\s*\d+\b', caseSensitive: false), ' ');

    // Keep letters and spaces only, then collapse whitespace
    text = text.replaceAll(RegExp(r'[^a-zA-ZçÇğĞıİöÖşŞüÜ\s]'), ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  static CatalogIngredient? _matchAliasCatalog(String normalizedLine) {
    final lineTokens =
        normalizedLine.split('_').where((t) => t.length >= 2).toSet();
    final longLineTokens = lineTokens.where((t) => t.length >= 5).toList();

    for (final entry in _priorityAliasFoodCatalog) {
      for (final alias in entry.aliases) {
        final aliasTokens = alias.split('_').where((t) => t.isNotEmpty).toList();
        if (aliasTokens.length > 1) {
          final allMatch = aliasTokens.every((at) {
            if (lineTokens.contains(at)) return true;
            if (at.length >= 5 &&
                longLineTokens.any((lt) => _isWithinOneEdit(lt, at))) {
              return true;
            }
            return false;
          });
          if (allMatch) return entry.item;
        } else if (aliasTokens.length == 1) {
          final at = aliasTokens.first;
          if (lineTokens.contains(at)) return entry.item;
          if (at.length >= 5 &&
              longLineTokens.any((lt) => _isWithinOneEdit(lt, at))) {
            return entry.item;
          }
        }
      }
    }
    return null;
  }

  /// Strictly token-based + 1-character fuzzy matcher against `IngredientCatalog`.
  /// Avoids false substring hits like `"sekerli"` matching `"seker"`.
  static CatalogIngredient? _matchCatalog(
    String normalizedLine,
    List<CatalogIngredient> sortedCatalog,
  ) {
    final lineTokens =
        normalizedLine.split('_').where((t) => t.length >= 2).toSet();
    final longLineTokens = lineTokens.where((t) => t.length >= 5).toList();

    // Pass 1: exact token match (single-word or multi-word)
    for (final item in sortedCatalog) {
      final key = item.ingredientKey;
      final nameKey = IngredientCatalog.normalizeKey(item.name);

      if (normalizedLine == key || normalizedLine == nameKey) {
        return item;
      }

      final keyTokens = key.split('_').where((t) => t.isNotEmpty).toList();
      if (keyTokens.isNotEmpty && keyTokens.every(lineTokens.contains)) {
        return item;
      }

      final nameTokens = nameKey.split('_').where((t) => t.isNotEmpty).toList();
      if (nameTokens.length > 1 && nameTokens.every(lineTokens.contains)) {
        return item;
      }
    }

    // Pass 2: 1-character OCR typo tolerance (Levenshtein distance <= 1)
    // for tokens >= 5 chars (e.g. `vumurta` -> `yumurta`, `domatss` -> `domates`).
    if (longLineTokens.isEmpty) return null;

    for (final item in sortedCatalog) {
      final keyTokens =
          item.ingredientKey.split('_').where((t) => t.isNotEmpty).toList();
      if (keyTokens.length == 1 && keyTokens.first.length >= 5) {
        final target = keyTokens.first;
        if (longLineTokens.any((tok) => _isWithinOneEdit(tok, target))) {
          return item;
        }
      } else if (keyTokens.length > 1) {
        final allFuzzyMatch = keyTokens.every((kt) {
          if (kt.length < 5) return lineTokens.contains(kt);
          return lineTokens.contains(kt) ||
              longLineTokens.any((tok) => _isWithinOneEdit(tok, kt));
        });
        if (allFuzzyMatch) return item;
      }
    }

    return null;
  }

  /// Fast Levenshtein check returning true if [a] and [b] differ by at most 1 edit.
  static bool _isWithinOneEdit(String a, String b) {
    final lenDiff = (a.length - b.length).abs();
    if (lenDiff > 1) return false;
    if (a == b) return true;

    var i = 0;
    var j = 0;
    var edits = 0;

    while (i < a.length && j < b.length) {
      if (a[i] == b[j]) {
        i++;
        j++;
      } else {
        edits++;
        if (edits > 1) return false;
        if (a.length > b.length) {
          i++;
        } else if (b.length > a.length) {
          j++;
        } else {
          i++;
          j++;
        }
      }
    }
    if (i < a.length || j < b.length) edits++;
    return edits <= 1;
  }

  static String _foldTurkish(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c');
  }

  static String _toTitleCase(String input) {
    return input
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) {
          final lower = w.toLowerCase();
          return '${lower[0].toUpperCase()}${lower.substring(1)}';
        })
        .join(' ');
  }
}
