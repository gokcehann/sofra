import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/food_network_image.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../logic/recipe_matching_engine.dart';

/// Module 2: Detailed Filtering & Dietary Restrictions screen.
/// Faithfully mirrors Stitch design `detayl_filtreleme_ve_k_s_tlar`.
class DetailedFilterScreen extends StatefulWidget {
  const DetailedFilterScreen({
    super.key,
    required this.initialCriteria,
  });

  final RecipeFilterCriteria initialCriteria;

  @override
  State<DetailedFilterScreen> createState() => _DetailedFilterScreenState();
}

class _DetailedFilterScreenState extends State<DetailedFilterScreen> {
  late RecipeFilterCriteria _draft;

  static const _mealOptions = [
    (key: 'kahvalti', label: 'Kahvaltı'),
    (key: 'ogle', label: 'Öğle'),
    (key: 'aksam', label: 'Akşam Yemeği'),
    (key: 'ara_ogun', label: 'Ara Öğün'),
    (key: 'tatli', label: 'Tatlı & Atıştırmalık'),
  ];

  static const _durationOptions = [
    (minutes: 15, label: '15 dk altı'),
    (minutes: 30, label: '30 dk altı'),
    (minutes: 45, label: '45 dk altı'),
    (minutes: null, label: 'Tümü'),
  ];

  static const _difficultyOptions = [
    (key: 'easy', label: 'Pratik / Kolay'),
    (key: 'medium', label: 'Orta Seviye'),
    (key: 'hard', label: 'Usta / Zor'),
  ];

  static const _equipmentOptions = [
    (key: 'tek_tava', emoji: '🍳', label: 'Sadece Tek Tava'),
    (key: 'firinsiz', emoji: '🔥', label: 'Fırınsız'),
    (key: 'airfryer', emoji: '🍟', label: 'Airfryer'),
    (key: 'minimum_bulasik', emoji: '✨', label: 'Minimum Bulaşık'),
    (key: 'duduklu', emoji: '⏱️', label: 'Düdüklü Tencere'),
  ];

  static const _dietOptions = [
    (key: 'bol_protein', emoji: '💪', label: 'Bol Protein'),
    (key: 'vegan', emoji: '🌱', label: 'Vegan'),
    (key: 'vejetaryen', emoji: '🥗', label: 'Vejetaryen'),
    (key: 'glutensiz', emoji: '🌾', label: 'Glutensiz'),
    (key: 'laktozsuz', emoji: '🥛', label: 'Laktozsuz'),
    (key: 'ogrenci_dostu', emoji: '🎓', label: 'Öğrenci Dostu (Bütçe)'),
    (key: 'dusuk_karb', emoji: '🥑', label: 'Düşük Karbonhidrat'),
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.initialCriteria;
  }

  void _toggleSetValue(Set<String> current, String key, void Function(Set<String>) apply) {
    final next = Set<String>.from(current);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    setState(() => apply(next));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final previewMatches = provider.previewFilter(_draft);
    final activeCount = _draft.activeDetailedGroupCount;
    final topMatch = previewMatches.isNotEmpty ? previewMatches.first : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Filtrele & Kısıtla',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _draft = _draft.clearDetailed()),
            child: const Text(
              'Temizle',
              style: TextStyle(
                color: AppColors.goldDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                // Summary Status Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: AppColors.goldSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          color: AppColors.goldDark,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Özelleştirilmiş Arama',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '$activeCount filtre grubu aktif',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                        ),
                        child: Text(
                          '${previewMatches.length} Tarif Uygun',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Section 1: Meal Type
                _SectionHeader(
                  icon: Icons.restaurant_rounded,
                  title: 'Öğün Tipi',
                  subtitle: 'Tarif aradığınız sofra anını belirleyin.',
                  trailing: 'Çoklu Seçim',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _mealOptions.map((opt) {
                    final selected = _draft.mealTypes.contains(opt.key);
                    return _FilterPill(
                      label: opt.label,
                      selected: selected,
                      onTap: () => _toggleSetValue(
                        _draft.mealTypes,
                        opt.key,
                        (s) => _draft = _draft.copyWith(mealTypes: s),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                // Section 2: Preparation Duration & Difficulty Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.schedule_rounded,
                        iconColor: AppColors.goldDark,
                        title: 'Hazırlama Süresi',
                        subtitle: 'Pişirme dahil toplam mutfak süresi.',
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 3.2,
                        children: _durationOptions.map((opt) {
                          final selected = _draft.maxMinutes == opt.minutes;
                          return GestureDetector(
                            onTap: () => setState(() {
                              if (opt.minutes == null) {
                                _draft = _draft.copyWith(clearMaxMinutes: true);
                              } else {
                                _draft = _draft.copyWith(maxMinutes: opt.minutes);
                              }
                            }),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.surfaceRecessed,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusPill,
                                ),
                              ),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      opt.minutes == null
                                          ? Icons.all_inclusive_rounded
                                          : Icons.timer_outlined,
                                      size: 16,
                                      color: selected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        opt.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : AppColors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      const _SectionHeader(
                        icon: Icons.speed_rounded,
                        iconColor: AppColors.goldDark,
                        title: 'Zorluk Derecesi',
                        subtitle: 'Teknik ve aşama karmaşıklığı.',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: _difficultyOptions.map((opt) {
                          final selected = _draft.difficulty == opt.key;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: opt.key == 'hard' ? 0 : 8,
                              ),
                              child: GestureDetector(
                                onTap: () => setState(() {
                                  if (selected) {
                                    _draft =
                                        _draft.copyWith(clearDifficulty: true);
                                  } else {
                                    _draft =
                                        _draft.copyWith(difficulty: opt.key);
                                  }
                                }),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.surfaceRecessed,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusPill,
                                    ),
                                  ),
                                  child: Text(
                                    opt.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Section 3: Equipment & Cleanup
                const _SectionHeader(
                  icon: Icons.soup_kitchen_outlined,
                  title: 'Ekipman & Mutfak Düzeni',
                  subtitle: 'Mutfaktaki dağınıklığı ve bulaşığı en aza indirin.',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _equipmentOptions.map((opt) {
                    final selected = _draft.equipment.contains(opt.key);
                    return _FilterPill(
                      emoji: opt.emoji,
                      label: opt.label,
                      selected: selected,
                      onTap: () => _toggleSetValue(
                        _draft.equipment,
                        opt.key,
                        (s) => _draft = _draft.copyWith(equipment: s),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // Section 4: Diet & Allergen Restrictions
                const _SectionHeader(
                  icon: Icons.eco_outlined,
                  title: 'Diyet & Alerjen Kısıtları',
                  subtitle: 'Beslenme tarzınıza ve hassasiyetlerinize tam uyum.',
                ),
                if (provider.userProfile.allergens.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Profil alerjenleri otomatik hariç tutuluyor: ${provider.userProfile.allergens.join(', ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _dietOptions.map((opt) {
                    final selected = _draft.dietTags.contains(opt.key);
                    return _FilterPill(
                      emoji: opt.emoji,
                      label: opt.label,
                      selected: selected,
                      onTap: () => _toggleSetValue(
                        _draft.dietTags,
                        opt.key,
                        (s) => _draft = _draft.copyWith(dietTags: s),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // Full Pantry Match Toggle Card
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.goldSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.kitchen_rounded,
                          color: AppColors.goldDark,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tam Dolap Uyumu',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Sadece kilerdeki malzemelerle (%100)',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _draft.onlyFullPantryMatch,
                        activeTrackColor: AppColors.gold,
                        activeThumbColor: Colors.white,
                        onChanged: (val) => setState(
                          () => _draft =
                              _draft.copyWith(onlyFullPantryMatch: val),
                        ),
                      ),
                    ],
                  ),
                ),

                // Featured Match Preview
                if (topMatch != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    ),
                    child: Row(
                      children: [
                        FoodNetworkImage(
                          imageUrl: topMatch.recipe.imageUrl,
                          width: 48,
                          height: 48,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ÖNE ÇIKAN EŞLEŞME · %${topMatch.matchPercent}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                topMatch.recipe.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.bolt_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Sticky Bottom Apply CTA
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () => Navigator.of(context).pop(_draft),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Tarifleri Göster (${previewMatches.length} Sonuç)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.iconColor = AppColors.primary,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? trailing;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: iconColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String? emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceRecessed,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
