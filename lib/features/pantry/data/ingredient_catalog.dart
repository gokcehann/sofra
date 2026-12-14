class CatalogIngredient {
  const CatalogIngredient({
    required this.ingredientKey,
    required this.name,
    required this.category,
    required this.defaultStorage,
    this.isBasic = false,
  });

  final String ingredientKey;
  final String name;
  final String category;
  final String defaultStorage;
  final bool isBasic;
}

/// Curated ingredient catalog aligned 1-to-1 with `SeedData.recipes` and
/// `SeedData.substitutionRules` normalized `ingredientKey` values.
abstract final class IngredientCatalog {
  static const List<String> categories = [
    'Sebze & Meyve',
    'Kahvaltılık & Süt',
    'Et & Protein',
    'Bakliyat & Tahıl',
    'Temel Malzemeler',
    'Sos & Baharat',
    'Genel',
  ];

  static const List<String> storageLocations = [
    'Buzdolabı',
    'Kiler',
    'Sebzelik',
    'Derin Dondurucu',
    'Şarküteri',
    'Kuru Bakliyat Dolabı',
    'Temel Malzeme',
  ];

  static const List<CatalogIngredient> items = [
    // Tariflerde sık geçen ve ikame kurallarında yer alan malzemeler
    CatalogIngredient(
      ingredientKey: 'sivi_krema',
      name: 'Sıvı Krema',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Buzdolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'taze_feslegen',
      name: 'Taze Fesleğen',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'dereotu',
      name: 'Dereotu',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'suzme_yogurt',
      name: 'Süzme Yoğurt',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Buzdolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'limon',
      name: 'Limon',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'parmesan',
      name: 'Parmesan Peyniri',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Şarküteri',
    ),
    CatalogIngredient(
      ingredientKey: 'tavuk_gogsu',
      name: 'Tavuk Göğsü',
      category: 'Et & Protein',
      defaultStorage: 'Derin Dondurucu',
    ),
    CatalogIngredient(
      ingredientKey: 'dana_kiyma',
      name: 'Dana Kıyma',
      category: 'Et & Protein',
      defaultStorage: 'Derin Dondurucu',
    ),
    CatalogIngredient(
      ingredientKey: 'yumurta',
      name: 'Yumurta',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Buzdolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'sut',
      name: 'Süt',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Buzdolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'badem_sutu',
      name: 'Badem Sütü',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Buzdolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'tereyagi',
      name: 'Tereyağı',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Şarküteri',
    ),
    CatalogIngredient(
      ingredientKey: 'kasar_peyniri',
      name: 'Kaşar Peyniri',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Şarküteri',
    ),
    CatalogIngredient(
      ingredientKey: 'beyaz_peynir',
      name: 'Beyaz Peynir',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Şarküteri',
    ),
    CatalogIngredient(
      ingredientKey: 'labne',
      name: 'Labne Peyniri',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Şarküteri',
    ),
    CatalogIngredient(
      ingredientKey: 'yogurt',
      name: 'Yoğurt',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Buzdolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'domates',
      name: 'Domates',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'yesil_biber',
      name: 'Yeşil Biber',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'kapya_biber',
      name: 'Kapya Biber',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'kuru_sogan',
      name: 'Kuru Soğan',
      category: 'Sebze & Meyve',
      defaultStorage: 'Kiler',
    ),
    CatalogIngredient(
      ingredientKey: 'taze_sogan',
      name: 'Taze Soğan',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'sarimsak',
      name: 'Sarımsak',
      category: 'Sebze & Meyve',
      defaultStorage: 'Kiler',
    ),
    CatalogIngredient(
      ingredientKey: 'mantar',
      name: 'Kültür Mantarı',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'kabak',
      name: 'Kabak',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'ispanak',
      name: 'Ispanak',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'maydanoz',
      name: 'Maydanoz',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'patates',
      name: 'Patates',
      category: 'Sebze & Meyve',
      defaultStorage: 'Kiler',
    ),
    CatalogIngredient(
      ingredientKey: 'havuc',
      name: 'Havuç',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'muz',
      name: 'Muz',
      category: 'Sebze & Meyve',
      defaultStorage: 'Kiler',
    ),
    CatalogIngredient(
      ingredientKey: 'makarna',
      name: 'Penne Makarna',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'pirinc',
      name: 'Baldo Pirinç',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'bulgur',
      name: 'Pilavlık Bulgur',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'kirmizi_mercimek',
      name: 'Kırmızı Mercimek',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'nohut',
      name: 'Haşlanmış Nohut',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'yulaf',
      name: 'Yulaf Ezmesi',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'galeta_unu',
      name: 'Galeta Unu',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'soya_sosu',
      name: 'Soya Sosu',
      category: 'Sos & Baharat',
      defaultStorage: 'Kiler',
    ),
    CatalogIngredient(
      ingredientKey: 'bal',
      name: 'Bal',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Kiler',
    ),
    CatalogIngredient(
      ingredientKey: 'pekmez',
      name: 'Üzüm Pekmezi',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Kiler',
    ),
    // Temel Malzemeler
    CatalogIngredient(
      ingredientKey: 'zeytinyagi',
      name: 'Zeytinyağı',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'tuz',
      name: 'Tuz',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'karabiber',
      name: 'Karabiber',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'pul_biber',
      name: 'Pul Biber',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'kekik',
      name: 'Kekik',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'nane',
      name: 'Kuru Nane',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'su',
      name: 'Su',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'domates_salcasi',
      name: 'Domates Salçası',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'un',
      name: 'Buğday Unu',
      category: 'Temel Malzemeler',
      defaultStorage: 'Kuru Bakliyat Dolabı',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'sirke',
      name: 'Elma Sirkesi',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'seker',
      name: 'Toz Şeker',
      category: 'Temel Malzemeler',
      defaultStorage: 'Temel Malzeme',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'kakao',
      name: 'Kakao',
      category: 'Temel Malzemeler',
      defaultStorage: 'Kiler',
      isBasic: true,
    ),
    CatalogIngredient(
      ingredientKey: 'patlican',
      name: 'Patlıcan',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'dolmalik_biber',
      name: 'Dolmalık Biber',
      category: 'Sebze & Meyve',
      defaultStorage: 'Sebzelik',
    ),
    CatalogIngredient(
      ingredientKey: 'kuru_fasulye',
      name: 'Kuru Fasulye',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'sehriye',
      name: 'Tel / Arpa Şehriye',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'irmik',
      name: 'İrmik',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'tarhana',
      name: 'Ev Tarhanası',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kuru Bakliyat Dolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'yufka',
      name: 'Yufka',
      category: 'Kahvaltılık & Süt',
      defaultStorage: 'Buzdolabı',
    ),
    CatalogIngredient(
      ingredientKey: 'ekmek',
      name: 'Ekmek',
      category: 'Bakliyat & Tahıl',
      defaultStorage: 'Kiler',
    ),
  ];

  static List<CatalogIngredient> get basicStaples =>
      items.where((item) => item.isBasic).toList();

  /// Converts any user-typed Turkish ingredient name into an ASCII `snake_case`
  /// key compatible with `PantryItem.ingredientKey` and `RecipeIngredient.ingredientKey`.
  static String normalizeKey(String raw) {
    final lower = raw
        .trim()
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
        .replaceAll('ç', 'c')
        .toLowerCase();

    return lower
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  /// Tries to match a free-text entry to a known catalog key first so that
  /// recipe matching works seamlessly even if the user types manually.
  static CatalogIngredient? findMatch(String input) {
    final normalized = normalizeKey(input);
    if (normalized.isEmpty) return null;
    for (final item in items) {
      if (item.ingredientKey == normalized ||
          normalizeKey(item.name) == normalized) {
        return item;
      }
    }
    return null;
  }
}
