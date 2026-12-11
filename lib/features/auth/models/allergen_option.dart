/// Represents a selectable allergen option mapped directly to the normalized
/// keys expected by `RecipeMatchingEngine` and `Recipe.allergens`.
class AllergenOption {
  const AllergenOption({
    required this.key,
    required this.label,
    required this.emoji,
  });

  /// Normalized key matched against `Recipe.allergens` (e.g. `gluten`, `laktoz`, `fistik`, `yumurta`).
  final String key;
  final String label;
  final String emoji;

  static const List<AllergenOption> defaults = [
    AllergenOption(key: 'gluten', label: 'Gluten', emoji: '🌾'),
    AllergenOption(key: 'laktoz', label: 'Laktoz / Süt', emoji: '🥛'),
    AllergenOption(key: 'fistik', label: 'Yer Fıstığı & Yemiş', emoji: '🥜'),
    AllergenOption(key: 'yumurta', label: 'Yumurta', emoji: '🥚'),
    AllergenOption(key: 'deniz_urunleri', label: 'Deniz Ürünleri', emoji: '🦐'),
    AllergenOption(key: 'soya', label: 'Soya', emoji: '🫘'),
    AllergenOption(key: 'susam', label: 'Susam & Tahin', emoji: '🥯'),
  ];

  /// Converts a user-entered custom sensitivity (e.g. "Çilek", "Kereviz")
  /// into a normalized ASCII lowercase key consistent with `Recipe.allergens`.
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
}
