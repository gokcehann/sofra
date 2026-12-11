import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../../shell/main_shell_screen.dart';
import '../screens/allergy_selection_screen.dart';
import '../screens/login_screen.dart';

/// Root entry gate routing users cleanly between:
/// - [LoginScreen] when signed out and not in Demo mode
/// - [AllergySelectionScreen] during post-register or Demo onboarding
/// - [MainShellScreen] when signed in or Demo mode is active
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();

    if (provider.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.primary,
                child: Icon(
                  Icons.soup_kitchen_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              SizedBox(height: 16),
              CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2.5,
              ),
            ],
          ),
        ),
      );
    }

    if (provider.isOnboardingAllergies) {
      return const AllergySelectionScreen();
    }

    if (provider.canEnterApp) {
      return const MainShellScreen();
    }

    return const LoginScreen();
  }
}
