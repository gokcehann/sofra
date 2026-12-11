import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Pure portion-scaling widget used inside recipe detail screens.
/// Uses [Expanded]/[Flexible] and [Wrap] throughout to prevent horizontal overflow
/// on narrow mobile viewports.
class PortionScalerWidget extends StatelessWidget {
  const PortionScalerWidget({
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

  List<int> get _quickPresets {
    final presets = <int>{1, 2, 4, 6, baseServings}
        .where((v) => v >= minServings && v <= maxServings)
        .toList()
      ..sort();
    return presets;
  }

  @override
  Widget build(BuildContext context) {
    final scaleFactor =
        baseServings > 0 ? (currentServings / baseServings) : 1.0;
    final scaleLabel = scaleFactor == scaleFactor.roundToDouble()
        ? '${scaleFactor.round()}x'
        : '${scaleFactor.toStringAsFixed(1).replaceAll('.', ',')}x';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Miktarlar ve kaloriler anında güncellenir',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
                    width: 40,
                    child: Text(
                      '$currentServings',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickPresets.map((preset) {
              final selected = preset == currentServings;
              return GestureDetector(
                onTap: () => onChanged(preset),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.gold
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(
                      color: selected ? AppColors.goldBorder : AppColors.border,
                    ),
                  ),
                  child: Text(
                    '$preset Kişi',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.auto_fix_high_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Şu an $currentServings kişilik ($scaleLabel) porsiyon görüntüleniyor · Baz: $baseServings kişi',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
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
