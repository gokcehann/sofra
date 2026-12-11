import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/providers/sofra_app_provider.dart';

/// Integration-ready stub for Person 1's "Sanal Kilerim & Temel Malzemeler" tab.
/// Connected to the live shared `pantry` Firestore collection so Person 2 can
/// toggle ingredients and verify real-time recipe match recalculation.
class PantryIntegrationTab extends StatelessWidget {
  const PantryIntegrationTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final basics = provider.pantryItems.where((i) => i.isBasic).toList();
    final others = provider.pantryItems.where((i) => !i.isBasic).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Sanal Kilerim',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              label: Text(
                '${provider.availablePantryCount} Hazır',
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              backgroundColor: AppColors.successSoft,
              side: BorderSide.none,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          _IntegrationBanner(
            title: '1. Kişi Entegrasyon Noktası · Sanal Kiler & Fiş OCR',
            description:
                'Ortak Firestore `pantry` koleksiyonuna bağlıdır. Malzemeleri açıp kapatarak Tarifler sekmesindeki yüzdelik eşleşmeyi canlı test edebilirsin.',
          ),
          const SizedBox(height: 16),
          const Text(
            'Temel Malzemeler (Evde Var / Yok)',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: basics.map((item) {
                return SwitchListTile.adaptive(
                  title: Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    item.storageLocation,
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: item.isAvailable,
                  activeTrackColor: AppColors.success,
                  onChanged: (_) => provider.togglePantryItem(item),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Dolaptaki Diğer Malzemeler',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...others.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: SwitchListTile.adaptive(
                  title: Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${item.category} · ${item.storageLocation}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: item.isAvailable,
                  activeTrackColor: AppColors.primary,
                  onChanged: (_) => provider.togglePantryItem(item),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Integration-ready stub for Person 1's "Alışveriş Listesi" tab.
class ShoppingIntegrationTab extends StatelessWidget {
  const ShoppingIntegrationTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final items = provider.shoppingItems;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Alışveriş Listesi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          _IntegrationBanner(
            title: '1. Kişi Entegrasyon Noktası · Alışveriş Listesi',
            description:
                'Tarif kartlarından veya Tarif Detay ekranından tek tıkla eklenen eksik malzemeler ortak `shopping_list` koleksiyonunda burada görünür.',
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 34,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Alışveriş listen henüz boş',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tariflerdeki kırmızı eksik malzeme kartlarından "+ Listeye Ekle"ye basarak burayı doldurabilirsin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                  ),
                ],
              ),
            )
          else
            ...items.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (item.amountNote.isNotEmpty)
                              Text(
                                item.amountNote,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Integration-ready stub for Person 1's "Profil, Favoriler & Pişirme Geçmişi" tab.
class ProfileIntegrationTab extends StatelessWidget {
  const ProfileIntegrationTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final profile = provider.userProfile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Profil',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          _IntegrationBanner(
            title: '1. Kişi Entegrasyon Noktası · Profil, Auth & Favoriler',
            description:
                'Firebase Auth oturumu açıldığında `users/{uid}` belgesi otomatik olarak bu sekmeye ve tüm tarif/kalori akışlarına bağlanır.',
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    profile.displayName.isNotEmpty
                        ? profile.displayName[0].toUpperCase()
                        : 'K',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        profile.email,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                const Text(
                  'Özet Bilgiler',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text('Günlük Kalori Hedefi: ${profile.dailyCalorieGoal} kcal'),
                const SizedBox(height: 4),
                Text('Favori Tarif Sayısı: ${profile.favoriteRecipeIds.length}'),
                const SizedBox(height: 4),
                Text(
                  'Firebase Durumu: ${provider.firestoreConnected ? "Firestore Bağlı" : "Yerel Önbellek Modu"}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IntegrationBanner extends StatelessWidget {
  const _IntegrationBanner({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.goldBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.goldDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
