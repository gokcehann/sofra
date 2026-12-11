import 'package:flutter/material.dart';

import '../../pantry/widgets/portion_scaler_widget.dart';

/// Integration contract slot for Person 1's "Porsiyon Ölçekleme" component.
/// Delegates directly to [PortionScalerWidget] while preserving the exact
/// `(baseServings, currentServings, onChanged)` signature.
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
    return PortionScalerWidget(
      baseServings: baseServings,
      currentServings: currentServings,
      onChanged: onChanged,
      minServings: minServings,
      maxServings: maxServings,
    );
  }
}
