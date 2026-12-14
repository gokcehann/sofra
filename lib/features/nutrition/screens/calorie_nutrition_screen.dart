import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/food_network_image.dart';
import '../../../data/models/daily_log.dart';
import '../../../data/providers/sofra_app_provider.dart';

/// Module 6: Daily Calorie Summary, Macro Bars, 7-Day Goal-Line Bar Chart & Meal Logs.
/// Faithfully mirrors Stitch design `haftal_k_kalori_ve_beslenme_i_statisti_i_1`.
class CalorieNutritionScreen extends StatefulWidget {
  const CalorieNutritionScreen({super.key});

  @override
  State<CalorieNutritionScreen> createState() => _CalorieNutritionScreenState();
}

class _CalorieNutritionScreenState extends State<CalorieNutritionScreen> {
  DateTime _selectedDate = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static const _shortDays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const _fullDays = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  static const _months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  String _formatTurkishNumber(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final posFromRight = s.length - i;
      buf.write(s[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buf.write('.');
      }
    }
    return buf.toString();
  }

  String _formatHeaderDate(DateTime date) {
    final today = _dateOnly(DateTime.now());
    final prefix = date == today ? 'Bugün, ' : '';
    return '$prefix${date.day} ${_months[date.month - 1]} ${_fullDays[date.weekday - 1]}';
  }

  String _formatWeekRange(List<({DateTime date, int calories})> week) {
    if (week.isEmpty) return '';
    final first = week.first.date;
    final last = week.last.date;
    if (first.month == last.month) {
      return '${first.day} - ${last.day} ${_months[last.month - 1]} Haftası';
    }
    return '${first.day} ${_months[first.month - 1]} - ${last.day} ${_months[last.month - 1]}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 180)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _selectedDate = _dateOnly(picked));
    }
  }

  Future<void> _openManualLogSheet(SofraAppProvider provider) async {
    final created = await showModalBottomSheet<DailyLog>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ManualMealLogSheet(
        userId: provider.userId,
        selectedDate: _selectedDate,
      ),
    );
    if (created != null) {
      await provider.addDailyLog(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SofraAppProvider>();
    final profile = provider.userProfile;
    final goal = profile.dailyCalorieGoal;

    final dayTotals = provider.totalsForDate(_selectedDate);
    final dayLogs = provider.logsForDate(_selectedDate);
    final week = provider.weeklyTotals(_selectedDate);
    final weeklyAvg = provider.weeklyAverageCalories(_selectedDate);
    final compliance = provider.weeklyGoalCompliancePercent(_selectedDate);

    final remaining = math.max(0, goal - dayTotals.calories);
    final completionPct = goal == 0
        ? 0
        : ((dayTotals.calories / goal) * 100).round().clamp(0, 150);
    final ringProgress =
        goal == 0 ? 0.0 : (dayTotals.calories / goal).clamp(0.0, 1.0);

    final statusLabel = dayTotals.calories == 0
        ? 'Henüz Kayıt Yok'
        : dayTotals.calories > goal
            ? 'Hedef Aşıldı'
            : 'Dengeli Gidiyor';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            // Header Bar
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.soup_kitchen_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Kalori & Beslenme',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _pickDate(),
                  icon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
                GestureDetector(
                  onTap: () => provider.setTabIndex(4),
                  child: const CircleAvatar(
                    radius: 17,
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      Icons.person_outline_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Selected Date Title
            Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatHeaderDate(_selectedDate),
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.event_note_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // 7-Day Selector Strip
            Row(
              children: List.generate(week.length, (i) {
                final entry = week[i];
                final isSelected = entry.date == _selectedDate;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == week.length - 1 ? 0 : 4),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedDate = entry.date),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _shortDays[i],
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.85)
                                    : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${entry.date.day}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 18),

            // Daily Calorie Summary Card (Ring + Remaining + Macro Bars)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard + 4),
                border: Border.all(color: AppColors.border),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Günlük Kalori Özeti',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: dayTotals.calories > goal
                              ? AppColors.goldSoft
                              : AppColors.primarySoft,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: dayTotals.calories > goal
                                ? AppColors.goldDark
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      // Circular Progress Ring
                      SizedBox(
                        width: 130,
                        height: 130,
                        child: CustomPaint(
                          painter: _CalorieRingPainter(
                            progress: ringProgress,
                            trackColor: AppColors.surfaceRecessed,
                            progressColor: AppColors.primary,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formatTurkishNumber(dayTotals.calories),
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  '/ ${_formatTurkishNumber(goal)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Right Stats Column
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Kalan Hedef',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  RichText(
                                    text: TextSpan(
                                      style: const TextStyle(
                                        color: AppColors.goldDark,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: _formatTurkishNumber(remaining),
                                        ),
                                        const TextSpan(
                                          text: ' kcal',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Tamamlanma',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '%$completionPct',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.trending_up_rounded,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Macro Progress Bars Box
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        _MacroProgressBar(
                          label: 'Protein',
                          current: dayTotals.protein,
                          target: profile.proteinGoalG,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        _MacroProgressBar(
                          label: 'Karbonhidrat',
                          current: dayTotals.carb,
                          target: profile.carbGoalG,
                          color: AppColors.gold,
                        ),
                        const SizedBox(height: 12),
                        _MacroProgressBar(
                          label: 'Yağ',
                          current: dayTotals.fat,
                          target: profile.fatGoalG,
                          color: AppColors.primaryContainer,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Weekly 7-Day Calorie Bar Chart Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard + 4),
                border: Border.all(color: AppColors.border),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Haftalık Kalori Grafiği',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatWeekRange(week),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.goldSoft,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusPill),
                        ),
                        child: Text(
                          '🎯 %$compliance Uyum',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.goldDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 7-Day Column Chart with Dashed Goal Line
                  SizedBox(
                    height: 185,
                    child: _WeeklyCalorieBarChart(
                      week: week,
                      selectedDate: _selectedDate,
                      dailyGoal: goal,
                      goalLabel: 'Hedef: ${_formatTurkishNumber(goal)}',
                      onDaySelected: (date) =>
                          setState(() => _selectedDate = date),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Weekly Average Footer Pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.bar_chart_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Haftalık Ortalama',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          _formatTurkishNumber(weeklyAvg),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Text(
                          ' kcal/gün',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Logged Meals Section Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedDate == _dateOnly(DateTime.now())
                        ? 'Bugün Kaydedilen Öğünler'
                        : 'Seçili Gün Öğünleri',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '${dayLogs.length} Öğün',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (dayLogs.isEmpty)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.restaurant_menu_rounded,
                      color: AppColors.textMuted,
                      size: 30,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Bu gün için henüz öğün kaydedilmemiş.',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tarif detayından "Bunu Yedim" butonuna basabilir veya aşağıdan manuel ekleyebilirsin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...dayLogs.map((log) {
                final timeStr =
                    '${log.loggedAt.hour.toString().padLeft(2, '0')}:${log.loggedAt.minute.toString().padLeft(2, '0')}';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Dismissible(
                    key: ValueKey(log.id),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => provider.deleteDailyLog(log.id),
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.white,
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          FoodNetworkImage(
                            imageUrl: log.imageUrl,
                            width: 50,
                            height: 50,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      log.mealType,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.goldDark,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    if (log.isPantryMatched)
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primarySoft,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'Kiler Eşleşmeli',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      )
                                    else
                                      Flexible(
                                        child: Text(
                                          '· $timeStr',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  log.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${log.calories}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Text(
                                'kcal',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

            const SizedBox(height: 10),

            // Manual Calorie / Meal Add CTA
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () => _openManualLogSheet(provider),
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text('+ Manuel Kalori / Öğün Ekle'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualMealLogSheet extends StatefulWidget {
  const _ManualMealLogSheet({
    required this.userId,
    required this.selectedDate,
  });

  final String userId;
  final DateTime selectedDate;

  @override
  State<_ManualMealLogSheet> createState() => _ManualMealLogSheetState();
}

class _ManualMealLogSheetState extends State<_ManualMealLogSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _calCtrl = TextEditingController();
  final TextEditingController _protCtrl = TextEditingController(text: '15');
  final TextEditingController _carbCtrl = TextEditingController(text: '25');
  final TextEditingController _fatCtrl = TextEditingController(text: '8');

  String _selectedMealType = 'ÖĞLE';
  String? _validationError;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _calCtrl.dispose();
    _protCtrl.dispose();
    _carbCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final cal = int.tryParse(_calCtrl.text.trim()) ?? 0;
    if (title.isEmpty || cal <= 0) {
      setState(() {
        _validationError = 'Lütfen öğün adı ve 0\'dan büyük bir kalori girin.';
      });
      return;
    }

    final now = DateTime.now();
    final logDate = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
      now.hour,
      now.minute,
    );

    final log = DailyLog(
      id: '${widget.userId}_${now.millisecondsSinceEpoch}',
      userId: widget.userId,
      dateKey: DailyLog.formatDateKey(widget.selectedDate),
      loggedAt: logDate,
      mealType: _selectedMealType,
      title: title,
      calories: cal.clamp(1, 20000),
      proteinG: (int.tryParse(_protCtrl.text.trim()) ?? 0).clamp(0, 2000),
      carbG: (int.tryParse(_carbCtrl.text.trim()) ?? 0).clamp(0, 3000),
      fatG: (int.tryParse(_fatCtrl.text.trim()) ?? 0).clamp(0, 1000),
    );

    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(log);
  }

  @override
  Widget build(BuildContext context) {
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Manuel Öğün / Kalori Ekle',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ['KAHVALTI', 'ÖĞLE', 'ARA ÖĞÜN', 'AKŞAM'].map((type) {
                final active = _selectedMealType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: active,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: active ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedMealType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Öğün Adı',
                hintText: 'Örn. Izgara Köfte & Salata',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _calCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: digitsOnly,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Kalori (kcal)',
                hintText: 'Örn. 420',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _protCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: digitsOnly,
                    decoration: const InputDecoration(
                      labelText: 'Protein (g)',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _carbCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: digitsOnly,
                    decoration: const InputDecoration(
                      labelText: 'Karb (g)',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _fatCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: digitsOnly,
                    decoration: const InputDecoration(
                      labelText: 'Yağ (g)',
                    ),
                  ),
                ),
              ],
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 10),
              Text(
                _validationError!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _submit,
                child: const Text('Günlüğe Kaydet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  _CalorieRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 11.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _MacroProgressBar extends StatelessWidget {
  const _MacroProgressBar({
    required this.label,
    required this.current,
    required this.target,
    required this.color,
  });

  final String label;
  final int current;
  final int target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = target <= 0 ? 0.0 : (current / target).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
                children: [
                  TextSpan(text: '${current}g'),
                  TextSpan(
                    text: ' / ${target}g',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _WeeklyCalorieBarChart extends StatelessWidget {
  const _WeeklyCalorieBarChart({
    required this.week,
    required this.selectedDate,
    required this.dailyGoal,
    required this.goalLabel,
    required this.onDaySelected,
  });

  final List<({DateTime date, int calories})> week;
  final DateTime selectedDate;
  final int dailyGoal;
  final String goalLabel;
  final ValueChanged<DateTime> onDaySelected;

  static const _shortDays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  @override
  Widget build(BuildContext context) {
    final maxData = week.fold<int>(
      dailyGoal,
      (prev, e) => math.max(prev, e.calories),
    );
    final maxY = (maxData * 1.25).ceilToDouble();

    return BarChart(
      BarChartData(
        maxY: maxY,
        minY: 0,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: dailyGoal.toDouble(),
              color: AppColors.textMuted.withValues(alpha: 0.45),
              strokeWidth: 1.3,
              dashArray: [5, 5],
              label: HorizontalLineLabel(
                show: true,
                alignment: Alignment.topRight,
                padding: const EdgeInsets.only(bottom: 4),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldDark,
                ),
                labelResolver: (_) => goalLabel,
              ),
            ),
          ],
        ),
        barTouchData: BarTouchData(
          enabled: true,
          touchCallback: (event, response) {
            if (event is FlTapUpEvent &&
                response != null &&
                response.spot != null) {
              final idx = response.spot!.touchedBarGroupIndex;
              if (idx >= 0 && idx < week.length) {
                onDaySelected(week[idx].date);
              }
            }
          },
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.primary,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final kcal = week[group.x].calories;
              return BarTooltipItem(
                '$kcal kcal',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= week.length) return const SizedBox();
                final cal = week[idx].calories;
                if (cal <= 0) {
                  return const Text(
                    '-',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  );
                }
                final label = cal >= 1000
                    ? '${(cal / 1000).toStringAsFixed(2)}k'
                    : '$cal';
                return Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: week[idx].date == selectedDate
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: week[idx].date == selectedDate
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= week.length) return const SizedBox();
                final isSelected = week[idx].date == selectedDate;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _shortDays[idx],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(week.length, (i) {
          final entry = week[i];
          final isSelected = entry.date == selectedDate;
          final overGoal = entry.calories > dailyGoal;
          final barColor = entry.calories <= 0
              ? AppColors.surfaceRecessed
              : isSelected
                  ? AppColors.primary
                  : overGoal
                      ? AppColors.gold
                      : const Color(0xFFF3A6AA);
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: entry.calories <= 0 ? 45 : entry.calories.toDouble(),
                width: 24,
                color: barColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                  bottom: Radius.circular(6),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
