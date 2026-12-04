import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/services/media_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/photo_avatar.dart';

const featureCategories = ['认知特征', '作息与习惯', '核心能力', '身体与健康', '偏好', '原则边界'];
const memoryMoodTags = ['沉思', '洞察', '静谧', '转折', '温暖', '警醒'];

/// Edit Self Identity (Name, Age, Gender, Bio, Avatar)
Future<void> showEditProfileDialog(
  BuildContext context,
  WidgetRef ref, {
  UserProfile? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EditProfileDialog(existing: existing),
  );
}

class _EditProfileDialog extends ConsumerStatefulWidget {
  const _EditProfileDialog({this.existing});

  final UserProfile? existing;

  @override
  ConsumerState<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _bioCtrl;
  late String _gender;
  String? _avatarData;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _ageCtrl = TextEditingController(text: e?.age?.toString() ?? '');
    _bioCtrl = TextEditingController(text: e?.bio ?? '');
    _gender = e?.gender ?? '未设定';
    _avatarData = e?.avatarData;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(databaseProvider).saveUserProfile(
          id: widget.existing?.id,
          name: _nameCtrl.text.trim(),
          age: int.tryParse(_ageCtrl.text.trim()),
          gender: _gender,
          bio: _bioCtrl.text.trim(),
          avatarData: _avatarData,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
                    const ArchiveCodeTag(code: 'IDENTITY', accent: true),
                    const SizedBox(width: 10),
                    Text(
                      '编辑个人基础档案',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      final uri = await MediaStorage.pickImageAsDataUri();
                      if (uri != null && mounted) {
                        setState(() => _avatarData = uri);
                      }
                    },
                    child: Stack(
                      children: [
                        StoredPhotoAvatar(
                          name: _nameCtrl.text.isEmpty ? '我' : _nameCtrl.text,
                          photoData: _avatarData,
                          size: 76,
                          borderColor: p.accentGold,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: p.accentGold,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.surface, width: 2),
                            ),
                            child: Icon(LucideIcons.camera,
                                size: 13, color: p.canvas),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: '名称 *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入名称' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '年龄',
                          hintText: '例如：26',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: ['男', '女', '非二元', '未设定'].contains(_gender)
                            ? _gender
                            : '未设定',
                        decoration: const InputDecoration(labelText: '性别'),
                        items: const ['男', '女', '非二元', '未设定']
                            .map((g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _gender = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bioCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: '核心信条 / 自我导语',
                    hintText: '一句话概括你的认知准则或当下坐标…',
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
                      onPressed: _submit,
                      child: const Text('保存档案'),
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

/// Add or Edit Personal Feature
Future<void> showFeatureEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  ProfileFeature? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _FeatureEditorDialog(existing: existing),
  );
}

class _FeatureEditorDialog extends ConsumerStatefulWidget {
  const _FeatureEditorDialog({this.existing});

  final ProfileFeature? existing;

  @override
  ConsumerState<_FeatureEditorDialog> createState() =>
      _FeatureEditorDialogState();
}

class _FeatureEditorDialogState extends ConsumerState<_FeatureEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _detailCtrl;
  late String _category;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _detailCtrl = TextEditingController(text: e?.detail ?? '');
    _category = (e != null && featureCategories.contains(e.category))
        ? e.category
        : featureCategories.first;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _detailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final e = widget.existing;
    await ref.read(databaseProvider).upsertFeature(
          ProfileFeaturesCompanion(
            id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
            title: drift.Value(_titleCtrl.text.trim()),
            category: drift.Value(_category),
            detail: drift.Value(_detailCtrl.text.trim()),
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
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
                    const ArchiveCodeTag(code: 'FEATURE', accent: true),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '新增个人 Feature' : '编辑 Feature',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: '特征名称 *',
                    hintText: '例如：夜间深度思考偏好、过敏体质、风险厌恶…',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入特征名称' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: '所属维度'),
                  items: featureCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _detailCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: '详细说明与自我观察',
                    hintText: '在什么条件下会触发、如何利用或规避…',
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
                      onPressed: _submit,
                      child: const Text('保存特征'),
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

/// Add or Edit a Timeline Life Stage
Future<void> showStageEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  LifeStage? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _StageEditorDialog(existing: existing),
  );
}

class _StageEditorDialog extends ConsumerStatefulWidget {
  const _StageEditorDialog({this.existing});

  final LifeStage? existing;

  @override
  ConsumerState<_StageEditorDialog> createState() => _StageEditorDialogState();
}

class _StageEditorDialogState extends ConsumerState<_StageEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _summaryCtrl;
  late DateTime _startDate;
  DateTime? _endDate;
  late bool _isOngoing;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _summaryCtrl = TextEditingController(text: e?.summary ?? '');
    _startDate = e?.startDate ?? DateTime.now();
    _endDate = e?.endDate;
    _isOngoing = e != null ? e.endDate == null : true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final e = widget.existing;
    await ref.read(databaseProvider).upsertLifeStage(
          LifeStagesCompanion(
            id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
            title: drift.Value(_titleCtrl.text.trim()),
            startDate: drift.Value(_startDate),
            endDate: drift.Value(_isOngoing ? null : (_endDate ?? DateTime.now())),
            summary: drift.Value(_summaryCtrl.text.trim()),
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy.MM');
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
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
                    const ArchiveCodeTag(code: 'TIMELINE', accent: true),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '新增人生阶段' : '编辑人生阶段',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: '阶段名称 *',
                    hintText: '例如：大学与系统思维启蒙期',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入阶段名称' : null,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime(1950),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setState(() => _startDate = picked);
                      },
                      icon: const Icon(LucideIcons.play, size: 16),
                      label: Text('开始：${dateFmt.format(_startDate)}'),
                    ),
                    if (!_isOngoing)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _endDate ?? DateTime.now(),
                            firstDate: DateTime(1950),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) setState(() => _endDate = picked);
                        },
                        icon: const Icon(LucideIcons.square, size: 16),
                        label: Text(
                          '结束：${dateFmt.format(_endDate ?? DateTime.now())}',
                        ),
                      ),
                    FilterChip(
                      label: const Text('至今（进行中）'),
                      selected: _isOngoing,
                      onSelected: (v) => setState(() => _isOngoing = v),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _summaryCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: '阶段总结与核心转变',
                    hintText: '这段时期的主线任务、关键选择和认知升级…',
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
                      onPressed: _submit,
                      child: const Text('保存阶段'),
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

/// Add or Edit a Memory Essay
Future<void> showMemoryEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  required List<LifeStage> stages,
  Memory? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _MemoryEditorDialog(stages: stages, existing: existing),
  );
}

class _MemoryEditorDialog extends ConsumerStatefulWidget {
  const _MemoryEditorDialog({
    required this.stages,
    this.existing,
  });

  final List<LifeStage> stages;
  final Memory? existing;

  @override
  ConsumerState<_MemoryEditorDialog> createState() =>
      _MemoryEditorDialogState();
}

class _MemoryEditorDialogState extends ConsumerState<_MemoryEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;
  late DateTime _memoryDate;
  late String _moodTag;
  int? _stageId;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _contentCtrl = TextEditingController(text: e?.content ?? '');
    _memoryDate = e?.memoryDate ?? DateTime.now();
    _moodTag = (e != null && memoryMoodTags.contains(e.moodTag))
        ? e.moodTag
        : memoryMoodTags.first;
    _stageId = e?.stageId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final e = widget.existing;
    final now = DateTime.now();
    await ref.read(databaseProvider).upsertMemory(
          MemoriesCompanion(
            id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
            title: drift.Value(_titleCtrl.text.trim()),
            content: drift.Value(_contentCtrl.text),
            memoryDate: drift.Value(_memoryDate),
            stageId: drift.Value(_stageId),
            moodTag: drift.Value(_moodTag),
            createdAt: e != null ? drift.Value(e.createdAt) : drift.Value(now),
            updatedAt: drift.Value(now),
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dateFmt = DateFormat('yyyy.MM.dd');

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 700),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
                child: Row(
                  children: [
                    const ArchiveCodeTag(code: 'MEMORY ESSAY', accent: true),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '撰写回忆小文章' : '编辑回忆录',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.border),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: '文章标题 *',
                          hintText: '给这段记忆定一个安静而准确的标题',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? '请输入标题' : null,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _memoryDate,
                                firstDate: DateTime(1950),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                setState(() => _memoryDate = picked);
                              }
                            },
                            icon: const Icon(LucideIcons.calendar,
                                size: 15),
                            label: Text('日期：${dateFmt.format(_memoryDate)}'),
                          ),
                          SizedBox(
                            width: 150,
                            child: DropdownButtonFormField<String>(
                              initialValue: _moodTag,
                              isDense: true,
                              decoration: const InputDecoration(labelText: '氛围'),
                              items: memoryMoodTags
                                  .map((m) => DropdownMenuItem(
                                        value: m,
                                        child: Text(m),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _moodTag = v);
                              },
                            ),
                          ),
                          if (widget.stages.isNotEmpty)
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<int?>(
                                initialValue: widget.stages
                                        .any((s) => s.id == _stageId)
                                    ? _stageId
                                    : null,
                                isDense: true,
                                decoration:
                                    const InputDecoration(labelText: '关联人生阶段'),
                                items: [
                                  const DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text('不关联阶段'),
                                  ),
                                  ...widget.stages.map(
                                    (s) => DropdownMenuItem<int?>(
                                      value: s.id,
                                      child: Text(
                                        s.title,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) => setState(() => _stageId = v),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _contentCtrl,
                        maxLines: 12,
                        minLines: 8,
                        style: const TextStyle(fontSize: 14.5, height: 1.7),
                        decoration: const InputDecoration(
                          labelText: '回忆正文',
                          alignLabelWithHint: true,
                          hintText: '写下当时的场景、细节、对话，以及多年后回看时的感受…',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: p.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _submit,
                      child: const Text('归档回忆'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editorial Reader Dialog for a Memory Essay
Future<void> showMemoryReaderDialog(
  BuildContext context, {
  required Memory memory,
  String? stageTitle,
  required VoidCallback onEdit,
}) {
  final dateFmt = DateFormat('yyyy.MM.dd');
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final p = ctx.palette;
      return Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640, maxHeight: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 20, 14, 14),
                child: Row(
                  children: [
                    ArchiveCodeTag(
                      code: 'MEM-${memory.id.toString().padLeft(3, '0')}',
                      accent: true,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dateFmt.format(memory.memoryDate),
                      style: ctx.monoStyle,
                    ),
                    const SizedBox(width: 8),
                    ArchiveCodeTag(code: memory.moodTag),
                    const Spacer(),
                    IconButton(
                      tooltip: '编辑',
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        onEdit();
                      },
                      icon: const Icon(LucideIcons.pencil, size: 18),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(LucideIcons.x, size: 18),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.border),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 22, 28, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        memory.title,
                        style: Theme.of(ctx).textTheme.headlineMedium,
                      ),
                      if (stageTitle != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          '阶段坐标：$stageTitle',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.accentCobalt,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SelectableText(
                        memory.content,
                        style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                              fontSize: 15,
                              height: 1.85,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
