import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/providers/sofra_app_provider.dart';
import '../nutrition/screens/calorie_nutrition_screen.dart';
import '../recipes/screens/home_recipes_screen.dart';
import 'teammate_integration_tabs.dart';

/// 5-Tab Main Navigation Shell:
/// 0: Tarifler (Ana Sayfa) [Person 2]
/// 1: Kilerim [Person 1 integration slot]
/// 2: Kalori [Person 2]
/// 3: Alışveriş [Person 1 integration slot]
/// 4: Profil [Person 1 integration slot]
class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  static const _screens = [
    HomeRecipesScreen(),
    PantryIntegrationTab(),
    CalorieNutritionScreen(),
    ShoppingIntegrationTab(),
    ProfileIntegrationTab(),
  ];

  static const _navItems = [
    (
      icon: Icons.soup_kitchen_outlined,
      activeIcon: Icons.soup_kitchen_rounded,
      label: 'Tarifler',
    ),
    (
      icon: Icons.kitchen_outlined,
      activeIcon: Icons.kitchen_rounded,
      label: 'Kilerim',
    ),
    (
      icon: Icons.local_fire_department_outlined,
      activeIcon: Icons.local_fire_department_rounded,
      label: 'Kalori',
    ),
    (
      icon: Icons.checklist_rounded,
      activeIcon: Icons.checklist_rounded,
      label: 'Alışveriş',
    ),
    (
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final currentIndex = provider.currentTabIndex;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              border: Border.all(color: AppColors.border),
              boxShadow: AppTheme.dockShadow,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_navItems.length, (index) {
                final item = _navItems[index];
                final isSelected = index == currentIndex;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => provider.setTabIndex(index),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.gold
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusPill),
                          ),
                          child: Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 22,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
