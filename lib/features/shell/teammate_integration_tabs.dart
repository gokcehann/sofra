import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/providers/sofra_app_provider.dart';
import '../pantry/screens/pantry_screen.dart';
import '../shopping/screens/shopping_list_screen.dart';

/// Person 1's "Sanal Kilerim & Temel Malzemeler" tab.
class PantryIntegrationTab extends StatelessWidget {
  const PantryIntegrationTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const PantryScreen();
  }
}

/// Person 1's "Alışveriş Listesi" tab.
class ShoppingIntegrationTab extends StatelessWidget {
  const ShoppingIntegrationTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShoppingListScreen();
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
