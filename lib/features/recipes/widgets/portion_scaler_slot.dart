import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Integration contract slot for Person 1's "Porsiyon Ölçekleme" component.
/// Person 1 can enhance or replace the internal UI while keeping this
/// `(baseServings, currentServings, onChanged)` signature intact.
class PortionScalerSlot extends StatelessWidget {
  const PortionScalerSlot({
    super.key,
    required this.baseServings,
    required this.currentServings,
    required this.onChanged,
    this.minServings = 1,
    this.maxServings = 12,
  });

  final int baseServings;
  final int currentServings;
  final ValueChanged<int> onChanged;
  final int minServings;
  final int maxServings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Akıllı Porsiyon Ölçekleyici',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Miktarlar ve kaloriler anında güncellenir',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CircleStepButton(
                    icon: Icons.remove_rounded,
                    filled: false,
                    enabled: currentServings > minServings,
                    onTap: () => onChanged(currentServings - 1),
                  ),
                  SizedBox(
                    width: 38,
                    child: Text(
                      '$currentServings',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _CircleStepButton(
                    icon: Icons.add_rounded,
                    filled: true,
                    enabled: currentServings < maxServings,
                    onTap: () => onChanged(currentServings + 1),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.auto_fix_high_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Şu an $currentServings Kişilik porsiyon görüntüleniyor (Baz: $baseServings kişi)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleStepButton extends StatelessWidget {
  const _CircleStepButton({
    required this.icon,
    required this.filled,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool filled;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.4,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: filled ? AppColors.primary : AppColors.surfaceRecessed,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18,
            color: filled ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
