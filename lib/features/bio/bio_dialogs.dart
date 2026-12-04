import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import 'bio_engine.dart';

Future<DateTime?> _pickDateTime(BuildContext context, DateTime initial) async {
  final date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      initial.hour,
      initial.minute,
    );
  }
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

/// 1. Record Sleep Session (1h sleep = 2h awake)
Future<void> showAddSleepDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _AddSleepDialog(),
  );
}

class _AddSleepDialog extends ConsumerStatefulWidget {
  const _AddSleepDialog();

  @override
  ConsumerState<_AddSleepDialog> createState() => _AddSleepDialogState();
}

class _AddSleepDialogState extends ConsumerState<_AddSleepDialog> {
  late DateTime _sleepStart;
  late DateTime _sleepEnd;
  int _quality = 4;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _sleepEnd = now;
    _sleepStart = now.subtract(const Duration(hours: 7, minutes: 30));
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _applyHoursPreset(double hours) {
    setState(() {
      _sleepStart =
          _sleepEnd.subtract(Duration(minutes: (hours * 60).round()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('MM.dd HH:mm');
    final duration = _sleepEnd.difference(_sleepStart);
    final valid = !duration.isNegative && duration.inMinutes > 0;
    final awakeBudget = valid ? Duration(seconds: duration.inSeconds * 2) : Duration.zero;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const ArchiveCodeTag(code: 'SLEEP', accent: true),
                  const SizedBox(width: 10),
                  Text('记录睡眠（1h 睡眠 = 2h 清醒）',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final h in [6.0, 7.0, 7.5, 8.0, 9.0])
                    ActionChip(
                      label: Text('${h == h.roundToDouble() ? h.toInt() : h}h'),
                      onPressed: () => _applyHoursPreset(h),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final dt = await _pickDateTime(context, _sleepStart);
                        if (dt != null) setState(() => _sleepStart = dt);
                      },
                      icon: const Icon(LucideIcons.moon, size: 16),
                      label: Text('入睡 ${fmt.format(_sleepStart)}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final dt = await _pickDateTime(context, _sleepEnd);
                        if (dt != null) setState(() => _sleepEnd = dt);
                      },
                      icon: const Icon(LucideIcons.sun, size: 16),
                      label: Text('醒来 ${fmt.format(_sleepEnd)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      valid
                          ? '睡眠时长 ${BioEngine.formatDurationHM(duration)}'
                          : '醒来时间需晚于入睡时间',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: valid ? p.textPrimary : p.toneConflict,
                      ),
                    ),
                    if (valid)
                      Text(
                        '清醒预算 ${BioEngine.formatDurationHM(awakeBudget)}',
                        style: context.monoStyle.copyWith(
                          color: p.accentGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text('睡眠质量：',
                      style: TextStyle(fontSize: 13, color: p.textSecondary)),
                  const SizedBox(width: 6),
                  for (int i = 1; i <= 5; i++)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _quality = i),
                      icon: Icon(
                        LucideIcons.star,
                        size: 19,
                        color: i <= _quality
                            ? p.toneCaution
                            : p.textMuted.withValues(alpha: 0.35),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: '睡眠备注（可选）',
                  hintText: '例如：午休、深睡充足、多梦…',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: !valid
                        ? null
                        : () async {
                            await ref.read(databaseProvider).upsertSleepLog(
                                  SleepLogsCompanion.insert(
                                    sleepStart: _sleepStart,
                                    sleepEnd: _sleepEnd,
                                    quality: drift.Value(_quality),
                                    note: drift.Value(_noteCtrl.text.trim()),
                                  ),
                                );
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    child: const Text('保存睡眠记录'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2. Record Meal / Snack Intake (in kJ 千焦)
Future<void> showAddMealDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _AddMealDialog(),
  );
}

class _AddMealDialog extends ConsumerStatefulWidget {
  const _AddMealDialog();

  @override
  ConsumerState<_AddMealDialog> createState() => _AddMealDialogState();
}

class _AddMealDialogState extends ConsumerState<_AddMealDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _kjCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _eatenAt = DateTime.now();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _kjCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('MM.dd HH:mm');
    final parsedKj = double.tryParse(_kjCtrl.text.trim());
    final equivKcal =
        parsedKj != null ? (parsedKj / kcalToKjFactor).toStringAsFixed(0) : null;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ArchiveCodeTag(code: 'DIET // kJ', accent: true),
                    const SizedBox(width: 10),
                    Text('记录饮食与千焦摄入',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: '餐食 / 零食名称 *',
                    hintText: '例如：午餐牛肉面、下午坚果零食、蛋白棒',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入食物名称' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _kjCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: '摄入能量（千焦 kJ）*',
                    hintText: '例如：2000',
                    suffixText: equivKcal != null ? '≈ $equivKcal kcal' : 'kJ',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return '请输入千焦数';
                    final val = double.tryParse(v.trim());
                    if (val == null || val <= 0) return '请输入大于 0 的千焦值';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final preset in [
                      ('小零食 500 kJ', 500),
                      ('轻食 1500 kJ', 1500),
                      ('标准正餐 2200 kJ', 2200),
                      ('大餐 3200 kJ', 3200),
                    ])
                      ActionChip(
                        label: Text(preset.$1, style: const TextStyle(fontSize: 11.5)),
                        onPressed: () {
                          _kjCtrl.text = preset.$2.toString();
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final dt = await _pickDateTime(context, _eatenAt);
                    if (dt != null) setState(() => _eatenAt = dt);
                  },
                  icon: const Icon(LucideIcons.clock, size: 16),
                  label: Text('进食时间：${fmt.format(_eatenAt)}'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: '备注（可选）',
                    hintText: '营养结构、饱腹感受等…',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '能量会自动累加进实时能量池，并随时间按基础代谢消耗、同时与运动大卡联动扣除。',
                  style: TextStyle(fontSize: 11.5, color: p.textMuted),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        if (!_formKey.currentState!.validate()) return;
                        await ref.read(databaseProvider).upsertMealLog(
                              MealLogsCompanion.insert(
                                title: _titleCtrl.text.trim(),
                                energyKj: double.parse(_kjCtrl.text.trim()),
                                eatenAt: drift.Value(_eatenAt),
                                note: drift.Value(_noteCtrl.text.trim()),
                              ),
                            );
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: const Text('记录饮食'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 3. Record Running or Custom Exercise (kcal 大卡 -> linked with Diet kJ)
Future<void> showAddExerciseDialog(
  BuildContext context,
  WidgetRef ref, {
  bool startAsCustom = false,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AddExerciseDialog(startAsCustom: startAsCustom),
  );
}

class _AddExerciseDialog extends ConsumerStatefulWidget {
  const _AddExerciseDialog({required this.startAsCustom});

  final bool startAsCustom;

  @override
  ConsumerState<_AddExerciseDialog> createState() => _AddExerciseDialogState();
}

class _AddExerciseDialogState extends ConsumerState<_AddExerciseDialog> {
  final _formKey = GlobalKey<FormState>();
  late bool _isRunning;
  late TextEditingController _nameCtrl;
  final _distanceCtrl = TextEditingController(text: '5.0');
  final _durationCtrl = TextEditingController(text: '30');
  final _kcalCtrl = TextEditingController(text: '320');
  final _noteCtrl = TextEditingController();
  DateTime _performedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _isRunning = !widget.startAsCustom;
    _nameCtrl = TextEditingController(text: _isRunning ? '户外跑步' : '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _distanceCtrl.dispose();
    _durationCtrl.dispose();
    _kcalCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('MM.dd HH:mm');
    final kcal = double.tryParse(_kcalCtrl.text.trim()) ?? 0;
    final equivKj = (kcal * kcalToKjFactor).toStringAsFixed(0);

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ArchiveCodeTag(code: 'EXERCISE', accent: true),
                    const SizedBox(width: 10),
                    Text('记录运动（与饮食能量池联动）',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 14),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      icon: Icon(LucideIcons.footprints, size: 16),
                      label: Text('跑步'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(LucideIcons.dumbbell, size: 16),
                      label: Text('自定义运动'),
                    ),
                  ],
                  selected: {_isRunning},
                  onSelectionChanged: (s) {
                    setState(() {
                      _isRunning = s.first;
                      if (_isRunning && _nameCtrl.text.trim().isEmpty) {
                        _nameCtrl.text = '户外跑步';
                      } else if (!_isRunning && _nameCtrl.text == '户外跑步') {
                        _nameCtrl.clear();
                      }
                    });
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: _isRunning ? '跑步名称 *' : '自定义运动名称 *',
                    hintText: _isRunning ? '例如：晨间慢跑、间歇跑' : '例如：力量训练、游泳、跳绳、拳击',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入运动名称' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_isRunning) ...[
                      Expanded(
                        child: TextFormField(
                          controller: _distanceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: '距离 (km)',
                            hintText: '5.0',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: TextFormField(
                        controller: _durationCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '时长 (分钟) *',
                          hintText: '30',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          return (n == null || n <= 0) ? '请输入时长' : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _kcalCtrl,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: '消耗大卡 (kcal) *',
                          hintText: '320',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          return (n == null || n <= 0) ? '请输入大卡' : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.accentCobalt.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    '饮食联动换算：${kcal.toStringAsFixed(0)} kcal × 4.184 = -$equivKj kJ（自动从实时能量池扣除）',
                    style: context.monoStyle.copyWith(
                      fontSize: 11,
                      color: p.accentCobalt,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final dt = await _pickDateTime(context, _performedAt);
                    if (dt != null) setState(() => _performedAt = dt);
                  },
                  icon: const Icon(LucideIcons.clock, size: 16),
                  label: Text('运动时间：${fmt.format(_performedAt)}'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: '运动备注（心率 / 组数 / 体感）',
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        if (!_formKey.currentState!.validate()) return;
                        await ref.read(databaseProvider).upsertExerciseLog(
                              ExerciseLogsCompanion.insert(
                                exerciseType:
                                    drift.Value(_isRunning ? 'running' : 'custom'),
                                name: drift.Value(_nameCtrl.text.trim()),
                                distanceKm: drift.Value(
                                  _isRunning
                                      ? double.tryParse(_distanceCtrl.text.trim())
                                      : null,
                                ),
                                durationMinutes: drift.Value(
                                  int.parse(_durationCtrl.text.trim()),
                                ),
                                caloriesKcal: double.parse(_kcalCtrl.text.trim()),
                                performedAt: drift.Value(_performedAt),
                                note: drift.Value(_noteCtrl.text.trim()),
                              ),
                            );
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: const Text('保存运动'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 4. Record Body Weight (kg)
Future<void> showAddWeightDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _AddWeightDialog(),
  );
}

class _AddWeightDialog extends ConsumerStatefulWidget {
  const _AddWeightDialog();

  @override
  ConsumerState<_AddWeightDialog> createState() => _AddWeightDialogState();
}

class _AddWeightDialogState extends ConsumerState<_AddWeightDialog> {
  final _formKey = GlobalKey<FormState>();
  final _weightCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _recordedAt = DateTime.now();

  @override
  void dispose() {
    _weightCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('yyyy.MM.dd HH:mm');
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: _formKey,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ArchiveCodeTag(code: 'WEIGHT', accent: true),
                    const SizedBox(width: 10),
                    Text('记录体重',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _weightCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '体重 (kg) *',
                    hintText: '例如：67.2',
                  ),
                  validator: (v) {
                    final val = double.tryParse(v?.trim() ?? '');
                    return (val == null || val <= 0) ? '请输入有效体重' : null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: '备注（可选）',
                    hintText: '例如：晨起空腹',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final dt = await _pickDateTime(context, _recordedAt);
                    if (dt != null) setState(() => _recordedAt = dt);
                  },
                  icon: const Icon(LucideIcons.calendar, size: 15),
                  label: Text(fmt.format(_recordedAt)),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        if (!_formKey.currentState!.validate()) return;
                        await ref.read(databaseProvider).addWeightLog(
                              WeightLogsCompanion.insert(
                                weightKg: double.parse(_weightCtrl.text.trim()),
                                recordedAt: drift.Value(_recordedAt),
                                note: drift.Value(_noteCtrl.text.trim()),
                              ),
                            );
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: const Text('保存体重'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 5. Configure Hourly Basal Energy Burn Rate (kJ / hour)
Future<void> showBasalBurnSettingDialog(
  BuildContext context,
  WidgetRef ref,
  double currentRate,
) {
  final ctrl = TextEditingController(text: currentRate.toStringAsFixed(0));
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('设定每小时基础能量消耗'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '用于计算进食后的千焦自然衰减速度（成年人日常静息基础消耗约 300–400 kJ/h，默认 350 kJ/h）。',
            style: TextStyle(fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '每小时消耗 (kJ/h)',
              suffixText: 'kJ/h',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () async {
            final parsed = double.tryParse(ctrl.text.trim());
            if (parsed != null && parsed >= 50 && parsed <= 1500) {
              await ref.read(databaseProvider).setBasalBurnKjPerHour(parsed);
            }
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('保存'),
        ),
      ],
    ),
  );
}
