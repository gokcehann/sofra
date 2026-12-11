import 'package:flutter/material.dart';

import '../pantry/screens/pantry_screen.dart';
import '../profile/screens/profile_screen.dart';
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

/// Person 1's "Profil, Alerji/Hedef Yönetimi & Favoriler" tab.
class ProfileIntegrationTab extends StatelessWidget {
  const ProfileIntegrationTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProfileScreen();
  }
}
