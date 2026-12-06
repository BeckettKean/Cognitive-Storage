import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';
import 'bio_dialogs.dart';
import 'bio_engine.dart';
import 'weight_chart_widget.dart';

class BioScreen extends ConsumerStatefulWidget {
  const BioScreen({super.key});

  @override
  ConsumerState<BioScreen> createState() => _BioScreenState();
}

class _BioScreenState extends ConsumerState<BioScreen> {
  int _subTab = 0;
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sleepLogs = ref.watch(sleepLogsStreamProvider).value ?? const [];
    final mealLogs = ref.watch(mealLogsStreamProvider).value ?? const [];
    final exerciseLogs =
        ref.watch(exerciseLogsStreamProvider).value ?? const [];
    final weightLogs = ref.watch(weightLogsStreamProvider).value ?? const [];
    final basalBurn = ref.watch(basalBurnKjPerHourProvider).value ?? 350.0;

    final sleepStatus =
        BioEngine.computeSleepBudget(sleepLogs: sleepLogs, now: _now);
    final energyStatus = BioEngine.computeEnergyReservoir(
      meals: mealLogs,
      exercises: exerciseLogs,
      basalBurnKjPerHour: basalBurn,
      now: _now,
    );

    final isDesktop = MediaQuery.sizeOf(context).width >= 860;
    final topInset = isDesktop ? 0.0 : MediaQuery.paddingOf(context).top;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 20,
        isDesktop ? 24 : topInset + 6,
        isDesktop ? 28 : 20,
        isDesktop ? 52 : 114,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Authentic Apple Health Large Title Header
              const AppleLargeTitleHeader(
                title: '生物',
                subtitle: '睡眠节律 · 饮食能量 · 运动与体重',
              ),

              const SizedBox(height: 16),

              // Apple Health Quick-Log Dock (4 soft-tinted circular icon buttons, ZERO brick pills!)
              AppleBentoCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                child: Row(
                  children: [
                    _BioQuickLogAction(
                      label: '记饮食',
                      icon: LucideIcons.utensils,
                      color: const Color(0xFFFF9500),
                      onTap: () => showAddMealDialog(context, ref),
                    ),
                    _BioQuickLogAction(
                      label: '记睡眠',
                      icon: LucideIcons.moon,
                      color: const Color(0xFF5856D6),
                      onTap: () => showAddSleepDialog(context, ref),
                    ),
                    _BioQuickLogAction(
                      label: '记运动',
                      icon: LucideIcons.footprints,
                      color: const Color(0xFF34C759),
                      onTap: () => showAddExerciseDialog(context, ref),
                    ),
                    _BioQuickLogAction(
                      label: '记体重',
                      icon: LucideIcons.weight,
                      color: const Color(0xFF007AFF),
                      onTap: () => showAddWeightDialog(context, ref),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Apple Health Dual Bento Ring Cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 740;
                  final sleepCard = _SleepBentoCard(
                    status: sleepStatus,
                    onAddSleep: () => showAddSleepDialog(context, ref),
                  );
                  final dietCard = _DietBentoCard(
                    status: energyStatus,
                    onTuneBasal: () =>
                        showBasalBurnSettingDialog(context, ref, basalBurn),
                  );
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: sleepCard),
                        const SizedBox(width: 16),
                        Expanded(child: dietCard),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      sleepCard,
                      const SizedBox(height: 14),
                      dietCard,
                    ],
                  );
                },
              ),

              const SizedBox(height: 26),

              // Apple Sliding Segmented Control
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ArchiveSegmentedTabs<int>(
                  items: [
                    ArchiveTabItem(
                      value: 0,
                      label: '饮食与能量 (${mealLogs.length})',
                    ),
                    ArchiveTabItem(
                      value: 1,
                      label: '睡眠 (${sleepLogs.length})',
                    ),
                    ArchiveTabItem(
                      value: 2,
                      label: '运动 (${exerciseLogs.length})',
                    ),
                    ArchiveTabItem(
                      value: 3,
                      label: '体重 (${weightLogs.length})',
                    ),
                  ],
                  selected: _subTab,
                  onChanged: (v) => setState(() => _subTab = v),
                ),
              ),

              const SizedBox(height: 18),

              if (_subTab == 0)
                _DietCoupledSection(
                  status: energyStatus,
                  meals: mealLogs,
                  onAddMeal: () => showAddMealDialog(context, ref),
                  onDeleteMeal: (id) =>
                      ref.read(databaseProvider).deleteMealLog(id),
                )
              else if (_subTab == 1)
                _SleepLogsSection(
                  logs: sleepLogs,
                  onAdd: () => showAddSleepDialog(context, ref),
                  onDelete: (id) =>
                      ref.read(databaseProvider).deleteSleepLog(id),
                )
              else if (_subTab == 2)
                _ExerciseLogsSection(
                  logs: exerciseLogs,
                  onAddRunning: () =>
                      showAddExerciseDialog(context, ref, startAsCustom: false),
                  onAddCustom: () =>
                      showAddExerciseDialog(context, ref, startAsCustom: true),
                  onDelete: (id) =>
                      ref.read(databaseProvider).deleteExerciseLog(id),
                )
              else
                _WeightSection(
                  logs: weightLogs,
                  onAdd: () => showAddWeightDialog(context, ref),
                  onDelete: (id) =>
                      ref.read(databaseProvider).deleteWeightLog(id),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepBentoCard extends StatelessWidget {
  const _SleepBentoCard({
    required this.status,
    required this.onAddSleep,
  });

  final SleepBudgetStatus? status;
  final VoidCallback onAddSleep;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final timeFmt = DateFormat('M月d日 HH:mm');

    if (status == null) {
      return AppleBentoCard(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.moon, size: 18, color: p.accentCobalt),
                const SizedBox(width: 8),
                Text('睡眠与清醒预算',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '记录上次睡眠时间，按「睡眠 1 小时 = 清醒 2 小时」实时推算剩余清醒时间。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onAddSleep, child: const Text('录入睡眠')),
          ],
        ),
      );
    }

    final s = status!;
    final isOver = s.isOverdrawn;
    final ringColor = isOver
        ? p.toneConflict
        : (s.usageRatio >= 0.8 ? p.toneCaution : p.accentCobalt);
    final remainingRatio = isOver ? 0.0 : (1.0 - s.usageRatio).clamp(0.0, 1.0);

    return AppleBentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.moon, size: 18, color: ringColor),
              const SizedBox(width: 8),
              Text('睡眠与清醒', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ringColor.withValues(alpha: p.isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isOver ? '已透支 · 建议入睡' : '1h 睡眠 = 2h 清醒',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: ringColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              AppleRingGauge(
                progress: remainingRatio,
                color: ringColor,
                size: 76,
                strokeWidth: 8.5,
                child: Text(
                  '${(remainingRatio * 100).round()}%',
                  style: context.monoStyle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOver ? '清醒额度已透支' : '剩余清醒时间',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      BioEngine.formatDurationHM(s.remainingAwake),
                      style: context.monoStyle.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '总预算 ${BioEngine.formatDurationHM(s.awakeBudget)}',
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                _MiniMetric(
                  label: '上次睡眠',
                  value: BioEngine.formatDurationHM(s.sleepDuration),
                ),
                _MiniMetric(
                  label: '已清醒',
                  value: BioEngine.formatDurationHM(s.elapsedAwake),
                ),
                _MiniMetric(
                  label: '建议入睡',
                  value: timeFmt.format(s.recommendedBedtime),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DietBentoCard extends StatelessWidget {
  const _DietBentoCard({
    required this.status,
    required this.onTuneBasal,
  });

  final EnergyReservoirStatus status;
  final VoidCallback onTuneBasal;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tierColor = switch (status.hungerTier) {
      HungerTier.notHungry => p.toneAlly,
      HungerTier.hungry => p.toneCaution,
      HungerTier.urgent => p.toneConflict,
    };
    final fillRatio = (status.currentEnergyKj / 2400.0).clamp(0.0, 1.0);

    return AppleBentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.flame,
                  size: 18, color: tierColor),
              const SizedBox(width: 8),
              Text('饮食能量池', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tierColor.withValues(alpha: p.isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: tierColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status.hungerTier.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tierColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              AppleRingGauge(
                progress: fillRatio,
                color: tierColor,
                size: 76,
                strokeWidth: 8.5,
                child: Text(
                  status.hungerTier.label.length <= 2
                      ? status.hungerTier.label
                      : '急需',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tierColor,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '当前可用能量储备',
                          style: TextStyle(
                              fontSize: 12.5, color: p.textSecondary),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: onTuneBasal,
                          child: Text(
                            '${status.basalBurnKjPerHour.toStringAsFixed(0)} kJ/h',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.accentGold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${status.currentEnergyKj.toStringAsFixed(0)} kJ',
                      style: context.monoStyle.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status.hungerTier.advice,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                _MiniMetric(
                  label: '24h 摄入',
                  value: '+${status.intakeLast24hKj.toStringAsFixed(0)} kJ',
                ),
                _MiniMetric(
                  label: '运动扣除',
                  value:
                      '-${status.exerciseBurnLast24hKcal.toStringAsFixed(0)} kcal',
                ),
                if (status.hoursUntilHungry != null)
                  _MiniMetric(
                    label: '距变饿',
                    value: '${status.hoursUntilHungry!.toStringAsFixed(1)}h',
                  )
                else if (status.hoursUntilUrgent != null)
                  _MiniMetric(
                    label: '距急需',
                    value: '${status.hoursUntilUrgent!.toStringAsFixed(1)}h',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ', style: TextStyle(fontSize: 12, color: p.textSecondary)),
        Text(
          value,
          style: context.monoStyle.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _DietCoupledSection extends StatelessWidget {
  const _DietCoupledSection({
    required this.status,
    required this.meals,
    required this.onAddMeal,
    required this.onDeleteMeal,
  });

  final EnergyReservoirStatus status;
  final List<MealLog> meals;
  final VoidCallback onAddMeal;
  final ValueChanged<int> onDeleteMeal;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('M月d日 HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (status.timelineSteps.isNotEmpty) ...[
          const DossierSectionHeader(
            code: '',
            title: '近 48 小时能量流（饮食累积 × 运动扣除）',
          ),
          const SizedBox(height: 12),
          AppleBentoCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: status.timelineSteps.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, indent: 56, color: p.border),
              itemBuilder: (context, index) {
                final step = status.timelineSteps[index];
                final color = step.isExercise ? p.accentGold : p.toneAlly;
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
                  leading: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.13),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      step.isExercise
                          ? LucideIcons.footprints
                          : LucideIcons.utensils,
                      size: 17,
                      color: color,
                    ),
                  ),
                  title: Text(
                    step.label,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    fmt.format(step.timestamp),
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${step.deltaKj >= 0 ? "+" : ""}${step.deltaKj.toStringAsFixed(0)} kJ',
                        style: context.monoStyle.copyWith(
                          fontSize: 13.5,
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '结余 ${step.balanceAfterKj.toStringAsFixed(0)} kJ',
                        style: TextStyle(fontSize: 11, color: p.textMuted),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
        DossierSectionHeader(
          code: '',
          title: '饮食记录 (${meals.length})',
          trailing: TextButton.icon(
            onPressed: onAddMeal,
            icon: const Icon(LucideIcons.plus, size: 17),
            label: const Text('记饮食'),
          ),
        ),
        const SizedBox(height: 12),
        if (meals.isEmpty)
          ArchiveEmptyState(
            icon: LucideIcons.utensils,
            title: '暂无饮食记录',
            subtitle: '记录每餐千焦数，系统将自动计算当下是否饥饿。',
            actionLabel: '记录第一餐',
            onAction: onAddMeal,
          )
        else
          AppleBentoCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: meals.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, indent: 18, color: p.border),
              itemBuilder: (context, index) {
                final m = meals[index];
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
                  leading: ArchiveCodeTag(
                    code: '+${m.energyKj.toStringAsFixed(0)} kJ',
                    accent: true,
                  ),
                  title: Text(m.title,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${fmt.format(m.eatenAt)}${m.note.isNotEmpty ? " · ${m.note}" : ""}',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  trailing: IconButton(
                    onPressed: () => onDeleteMeal(m.id),
                    icon: Icon(LucideIcons.trash2,
                        size: 18, color: p.textMuted),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SleepLogsSection extends StatelessWidget {
  const _SleepLogsSection({
    required this.logs,
    required this.onAdd,
    required this.onDelete,
  });

  final List<SleepLog> logs;
  final VoidCallback onAdd;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('M月d日 HH:mm');

    if (logs.isEmpty) {
      return ArchiveEmptyState(
        icon: LucideIcons.moon,
        title: '暂无睡眠记录',
        subtitle: '按「1 小时睡眠 = 2 小时清醒」追踪剩余清醒时间。',
        actionLabel: '记录睡眠',
        onAction: onAdd,
      );
    }

    return AppleBentoCard(
      padding: EdgeInsets.zero,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: logs.length,
        separatorBuilder: (_, _) =>
            Divider(height: 1, indent: 18, color: p.border),
        itemBuilder: (context, index) {
          final s = logs[index];
          final dur = s.sleepEnd.difference(s.sleepStart);
          final awake = Duration(seconds: dur.inSeconds * 2);
          return ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            leading: ArchiveCodeTag(
              code: BioEngine.formatDurationHM(dur),
              accent: index == 0,
            ),
            title: Text(
              '${fmt.format(s.sleepStart)} → ${fmt.format(s.sleepEnd)}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '清醒预算 ${BioEngine.formatDurationHM(awake)} · ${"★" * s.quality}${s.note.isNotEmpty ? " · ${s.note}" : ""}',
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
            trailing: IconButton(
              onPressed: () => onDelete(s.id),
              icon: Icon(LucideIcons.trash2,
                  size: 18, color: p.textMuted),
            ),
          );
        },
      ),
    );
  }
}

class _ExerciseLogsSection extends StatelessWidget {
  const _ExerciseLogsSection({
    required this.logs,
    required this.onAddRunning,
    required this.onAddCustom,
    required this.onDelete,
  });

  final List<ExerciseLog> logs;
  final VoidCallback onAddRunning;
  final VoidCallback onAddCustom;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('M月d日 HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: onAddRunning,
              icon: const Icon(LucideIcons.footprints, size: 16),
              label: const Text('记录跑步'),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: onAddCustom,
              icon: const Icon(LucideIcons.dumbbell, size: 16),
              label: const Text('自定义运动'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (logs.isEmpty)
          ArchiveEmptyState(
            icon: LucideIcons.footprints,
            title: '暂无运动记录',
            subtitle: '记录跑步或自定义运动大卡，将自动换算千焦与饮食系统联动。',
            actionLabel: '记录跑步',
            onAction: onAddRunning,
          )
        else
          AppleBentoCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, indent: 64, color: p.border),
              itemBuilder: (context, index) {
                final ex = logs[index];
                final isRun = ex.exerciseType == 'running';
                final kj = (ex.caloriesKcal * kcalToKjFactor).toStringAsFixed(0);
                final color = isRun ? p.toneCaution : p.accentCobalt;
                String paceStr = '';
                if (isRun &&
                    ex.distanceKm != null &&
                    ex.distanceKm! > 0 &&
                    ex.durationMinutes > 0) {
                  final paceMin = ex.durationMinutes / ex.distanceKm!;
                  final mins = paceMin.floor();
                  final secs = ((paceMin - mins) * 60).round();
                  paceStr =
                      ' · 配速 $mins\'${secs.toString().padLeft(2, '0')}"/km';
                }

                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.13),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isRun
                          ? LucideIcons.footprints
                          : LucideIcons.dumbbell,
                      size: 19,
                      color: color,
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          ex.name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ArchiveCodeTag(
                        code: '-${ex.caloriesKcal.toStringAsFixed(0)} kcal',
                        accent: true,
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${fmt.format(ex.performedAt)} · ${ex.durationMinutes} min'
                    '${ex.distanceKm != null ? " · ${ex.distanceKm!.toStringAsFixed(2)} km$paceStr" : ""}'
                    ' · 联动 -$kj kJ'
                    '${ex.note.isNotEmpty ? " · ${ex.note}" : ""}',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  trailing: IconButton(
                    onPressed: () => onDelete(ex.id),
                    icon: Icon(LucideIcons.trash2,
                        size: 18, color: p.textMuted),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _WeightSection extends StatelessWidget {
  const _WeightSection({
    required this.logs,
    required this.onAdd,
    required this.onDelete,
  });

  final List<WeightLog> logs;
  final VoidCallback onAdd;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('yyyy.MM.dd HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WeightTrendChart(logs: logs),
        const SizedBox(height: 16),
        if (logs.isNotEmpty)
          AppleBentoCard(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, indent: 18, color: p.border),
              itemBuilder: (context, index) {
                final rev = logs.length - 1 - index;
                final w = logs[rev];
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                  leading: Text(
                    fmt.format(w.recordedAt),
                    style: TextStyle(fontSize: 12.5, color: p.textMuted),
                  ),
                  title: Text(
                    '${w.weightKg.toStringAsFixed(1)} kg',
                    style: context.monoStyle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: w.note.isNotEmpty
                      ? Text(w.note,
                          style:
                              TextStyle(fontSize: 12, color: p.textSecondary))
                      : null,
                  trailing: IconButton(
                    onPressed: () => onDelete(w.id),
                    icon: Icon(LucideIcons.x,
                        size: 16, color: p.textMuted),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Apple Health soft-tinted circular quick-log tile (zero solid button bricks)
class _BioQuickLogAction extends StatelessWidget {
  const _BioQuickLogAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: AppleTapScale(
        semanticsLabel: label,
        pressedScale: 0.93,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: p.isDark ? 0.22 : 0.13),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
