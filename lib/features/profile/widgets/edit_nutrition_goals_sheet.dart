import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/providers/sofra_app_provider.dart';

/// Bottom sheet for updating daily calorie & macro goals within Firestore
/// security-rule bounds:
/// - dailyCalorieGoal: 500..10000
/// - proteinGoalG: 0..1000
/// - carbGoalG: 0..2000
/// - fatGoalG: 0..500
class EditNutritionGoalsSheet extends StatefulWidget {
  const EditNutritionGoalsSheet({super.key, required this.profile});

  final UserProfile profile;

  static Future<void> show(
    BuildContext context, {
    required UserProfile profile,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
      ),
      builder: (_) => EditNutritionGoalsSheet(profile: profile),
    );
  }

  @override
  State<EditNutritionGoalsSheet> createState() =>
      _EditNutritionGoalsSheetState();
}

class _EditNutritionGoalsSheetState extends State<EditNutritionGoalsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _calController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbController;
  late final TextEditingController _fatController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _calController =
        TextEditingController(text: '${widget.profile.dailyCalorieGoal}');
    _proteinController =
        TextEditingController(text: '${widget.profile.proteinGoalG}');
    _carbController =
        TextEditingController(text: '${widget.profile.carbGoalG}');
    _fatController = TextEditingController(text: '${widget.profile.fatGoalG}');
  }

  @override
  void dispose() {
    _calController.dispose();
    _proteinController.dispose();
    _carbController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  String? _validateInt(String? raw, int min, int max, String label) {
    final val = int.tryParse(raw?.trim() ?? '');
    if (val == null) return '$label sayısal olmalıdır.';
    if (val < min || val > max) {
      return '$label $min ile $max arasında olmalıdır.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);

    await context.read<SofraAppProvider>().updateNutritionGoals(
          dailyCalorieGoal: int.parse(_calController.text.trim()),
          proteinGoalG: int.parse(_proteinController.text.trim()),
          carbGoalG: int.parse(_carbController.text.trim()),
          fatGoalG: int.parse(_fatController.text.trim()),
        );

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Günlük kalori ve makro hedeflerin güncellendi.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Kalori & Makro Hedefleri',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const Text(
                  'Hedeflerin Kalori & Beslenme sekmesindeki günlük grafiklere anında yansır.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                _NumberField(
                  controller: _calController,
                  label: 'Günlük Kalori Hedefi (kcal)',
                  hint: '500 – 10000',
                  icon: Icons.local_fire_department_rounded,
                  validator: (v) => _validateInt(v, 500, 10000, 'Kalori'),
                ),
                const SizedBox(height: 12),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _NumberField(
                        controller: _proteinController,
                        label: 'Protein (g)',
                        hint: '0–1000',
                        icon: Icons.fitness_center_rounded,
                        validator: (v) => _validateInt(v, 0, 1000, 'Protein'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _NumberField(
                        controller: _carbController,
                        label: 'Karb (g)',
                        hint: '0–2000',
                        icon: Icons.grain_rounded,
                        validator: (v) => _validateInt(v, 0, 2000, 'Karb'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _NumberField(
                  controller: _fatController,
                  label: 'Yağ Hedefi (g)',
                  hint: '0 – 500',
                  icon: Icons.water_drop_outlined,
                  validator: (v) => _validateInt(v, 0, 500, 'Yağ'),
                ),
                const SizedBox(height: 18),

                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Hedefleri Kaydet'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 19, color: AppColors.textMuted),
          ),
          validator: validator,
        ),
      ],
    );
  }
}
