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

/// Add or Edit a Person Dossier
Future<int?> showPersonEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  PeopleData? existing,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _PersonEditorDialog(existing: existing),
  );
}

class _PersonEditorDialog extends ConsumerStatefulWidget {
  const _PersonEditorDialog({this.existing});

  final PeopleData? existing;

  @override
  ConsumerState<_PersonEditorDialog> createState() =>
      _PersonEditorDialogState();
}

class _PersonEditorDialogState extends ConsumerState<_PersonEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _aliasCtrl;
  late TextEditingController _appearanceCtrl;
  late TextEditingController _clothingCtrl;
  late TextEditingController _interestCtrl;
  late TextEditingController _notesCtrl;
  late InterestTone _tone;
  String? _photoData;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _aliasCtrl = TextEditingController(text: e?.alias ?? '');
    _appearanceCtrl = TextEditingController(text: e?.appearanceDesc ?? '');
    _clothingCtrl = TextEditingController(text: e?.frequentClothing ?? '');
    _interestCtrl = TextEditingController(text: e?.interestWithMe ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _tone = InterestTone.fromCode(e?.interestWithMeType);
    _photoData = e?.photoData;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _aliasCtrl.dispose();
    _appearanceCtrl.dispose();
    _clothingCtrl.dispose();
    _interestCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final uri = await MediaStorage.pickImageAsDataUri();
    if (uri != null && mounted) {
      setState(() => _photoData = uri);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final db = ref.read(databaseProvider);
    final now = DateTime.now();
    final e = widget.existing;

    final id = await db.upsertPerson(
      PeopleCompanion(
        id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
        name: drift.Value(_nameCtrl.text.trim()),
        alias: drift.Value(_aliasCtrl.text.trim()),
        photoData: drift.Value(_photoData),
        appearanceDesc: drift.Value(_appearanceCtrl.text.trim()),
        frequentClothing: drift.Value(_clothingCtrl.text.trim()),
        interestWithMe: drift.Value(_interestCtrl.text.trim()),
        interestWithMeType: drift.Value(_tone.code),
        notes: drift.Value(_notesCtrl.text.trim()),
        createdAt: e != null ? drift.Value(e.createdAt) : drift.Value(now),
        updatedAt: drift.Value(now),
      ),
    );
    if (mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
                child: Row(
                  children: [
                    ArchiveCodeTag(
                      code: widget.existing == null
                          ? 'NEW DOSSIER'
                          : 'EDIT CS-P${widget.existing!.id.toString().padLeft(3, '0')}',
                      accent: true,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '新建人脉档案' : '编辑人脉档案',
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
                      // Photo + Name Row
                      Row(
                        children: [
                          GestureDetector(
                            onTap: _pickPhoto,
                            child: Stack(
                              children: [
                                StoredPhotoAvatar(
                                  name: _nameCtrl.text.isEmpty
                                      ? '?'
                                      : _nameCtrl.text,
                                  photoData: _photoData,
                                  size: 68,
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
                                      border: Border.all(
                                        color: p.surface,
                                        width: 2,
                                      ),
                                    ),
                                    child: Icon(
                                      LucideIcons.camera,
                                      size: 13,
                                      color: p.canvas,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: _nameCtrl,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: '姓名 / 名称 *',
                                    hintText: '例如：林砚舟',
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? '请输入人物名称'
                                          : null,
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _aliasCtrl,
                                  decoration: const InputDecoration(
                                    labelText: '别称 / 称呼（可选）',
                                    hintText: '例如：林总、大学室友',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_photoData != null) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => setState(() => _photoData = null),
                            icon: const Icon(LucideIcons.trash2, size: 15),
                            label: const Text('移除照片'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _appearanceCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: '外貌与体态描述',
                          hintText: '身高体型、五官特征、神态动作、习惯性小动作…',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _clothingCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: '常穿衣服 / 风格特征',
                          hintText: '色系、常见单品、配饰、鞋履等…',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '与我利益关系定性',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: InterestTone.values.map((t) {
                          final active = t == _tone;
                          final c = p.colorForTone(t);
                          return ChoiceChip(
                            label: Text(t.label),
                            selected: active,
                            showCheckmark: false,
                            selectedColor: c.withValues(alpha: 0.2),
                            side: BorderSide(
                              color: active ? c : p.border,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: active ? c : p.textSecondary,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.normal,
                            ),
                            onSelected: (_) => setState(() => _tone = t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _interestCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: '与我利益关系详述',
                          hintText: '彼此的核心诉求、互利点、潜在风险或博弈边界…',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: '补充观察与沟通备忘',
                          hintText: '禁忌、偏好、习惯回复时间等…',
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
                      child: Text(widget.existing == null ? '创建档案' : '保存修改'),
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

/// Add or Edit an Event or Sub-Event for a Person
Future<void> showEventEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  required int personId,
  int? parentEventId,
  String? parentEventTitle,
  PersonEvent? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EventEditorDialog(
      personId: personId,
      parentEventId: parentEventId,
      parentEventTitle: parentEventTitle,
      existing: existing,
    ),
  );
}

class _EventEditorDialog extends ConsumerStatefulWidget {
  const _EventEditorDialog({
    required this.personId,
    this.parentEventId,
    this.parentEventTitle,
    this.existing,
  });

  final int personId;
  final int? parentEventId;
  final String? parentEventTitle;
  final PersonEvent? existing;

  @override
  ConsumerState<_EventEditorDialog> createState() => _EventEditorDialogState();
}

class _EventEditorDialogState extends ConsumerState<_EventEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  DateTime? _eventDate;
  late int _importance;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _eventDate = e?.eventDate ?? DateTime.now();
    _importance = e?.importance ?? 1;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _eventDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final db = ref.read(databaseProvider);
    final e = widget.existing;
    await db.upsertPersonEvent(
      PersonEventsCompanion(
        id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
        personId: drift.Value(widget.personId),
        parentEventId: drift.Value(e?.parentEventId ?? widget.parentEventId),
        title: drift.Value(_titleCtrl.text.trim()),
        description: drift.Value(_descCtrl.text.trim()),
        eventDate: drift.Value(_eventDate),
        importance: drift.Value(_importance),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isSub =
        (widget.existing?.parentEventId ?? widget.parentEventId) != null;
    final dateFmt = DateFormat('yyyy.MM.dd');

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
                    ArchiveCodeTag(
                      code: isSub ? 'SUB-EVENT' : 'EVENT',
                      accent: true,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.existing != null
                            ? (isSub ? '编辑子事件' : '编辑事件')
                            : (isSub ? '添加子事件' : '添加关键事件'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                if (widget.parentEventTitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '隶属于主事件：${widget.parentEventTitle}',
                    style: TextStyle(fontSize: 12, color: p.accentCobalt),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(
                    labelText: isSub ? '子事件标题 *' : '事件标题 *',
                    hintText: '简洁概括发生的事实或转折点',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入标题' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: '经过、细节与推理备注',
                    hintText: '时间地点、对话要点、各方态度及后续影响…',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(LucideIcons.calendar, size: 15),
                      label: Text(
                        _eventDate != null
                            ? dateFmt.format(_eventDate!)
                            : '选择日期',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 1, label: Text('普通')),
                          ButtonSegment(value: 2, label: Text('关键')),
                          ButtonSegment(value: 3, label: Text('核心')),
                        ],
                        selected: {_importance},
                        onSelectionChanged: (s) =>
                            setState(() => _importance = s.first),
                      ),
                    ),
                  ],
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
                      child: const Text('保存事件'),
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

/// Create or Edit an Interest Relationship between ANY two People
Future<void> showRelationEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  required List<PeopleData> allPeople,
  int? initialSourcePersonId,
  PersonRelation? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _RelationEditorDialog(
      allPeople: allPeople,
      initialSourcePersonId: initialSourcePersonId,
      existing: existing,
    ),
  );
}

class _RelationEditorDialog extends ConsumerStatefulWidget {
  const _RelationEditorDialog({
    required this.allPeople,
    this.initialSourcePersonId,
    this.existing,
  });

  final List<PeopleData> allPeople;
  final int? initialSourcePersonId;
  final PersonRelation? existing;

  @override
  ConsumerState<_RelationEditorDialog> createState() =>
      _RelationEditorDialogState();
}

class _RelationEditorDialogState extends ConsumerState<_RelationEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late int _sourceId;
  late int _targetId;
  late TextEditingController _labelCtrl;
  late TextEditingController _descCtrl;
  late InterestTone _tone;
  late bool _isBidirectional;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _sourceId = e?.sourcePersonId ??
        widget.initialSourcePersonId ??
        widget.allPeople.first.id;
    final defaultTarget = widget.allPeople
        .firstWhere((p) => p.id != _sourceId, orElse: () => widget.allPeople.first)
        .id;
    _targetId = e?.targetPersonId ?? defaultTarget;
    _labelCtrl = TextEditingController(text: e?.relationLabel ?? '');
    _descCtrl = TextEditingController(text: e?.interestDescription ?? '');
    _tone = InterestTone.fromCode(e?.relationTone);
    _isBidirectional = e?.isBidirectional ?? true;
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_sourceId == _targetId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择两个不同的人脉对象建立关系')),
      );
      return;
    }
    final db = ref.read(databaseProvider);
    final e = widget.existing;
    await db.upsertPersonRelation(
      PersonRelationsCompanion(
        id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
        sourcePersonId: drift.Value(_sourceId),
        targetPersonId: drift.Value(_targetId),
        relationLabel: drift.Value(_labelCtrl.text.trim()),
        interestDescription: drift.Value(_descCtrl.text.trim()),
        relationTone: drift.Value(_tone.code),
        isBidirectional: drift.Value(_isBidirectional),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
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
                    const ArchiveCodeTag(code: 'LINK', accent: true),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '建立人脉间利益关系' : '编辑人脉关系',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _sourceId,
                        decoration: const InputDecoration(labelText: '人脉 A'),
                        items: widget.allPeople
                            .map(
                              (person) => DropdownMenuItem(
                                value: person.id,
                                child: Text(person.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _sourceId = v);
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        _isBidirectional
                            ? LucideIcons.arrowLeftRight
                            : LucideIcons.arrowRight,
                        color: p.accentGold,
                      ),
                    ),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _targetId,
                        decoration: const InputDecoration(labelText: '人脉 B'),
                        items: widget.allPeople
                            .map(
                              (person) => DropdownMenuItem(
                                value: person.id,
                                child: Text(person.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _targetId = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('双向对等关系', style: TextStyle(fontSize: 13.5)),
                  subtitle: Text(
                    _isBidirectional ? 'A ↔ B 互相作用' : 'A → B 单向指向（如上下级/单方依赖）',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  value: _isBidirectional,
                  onChanged: (v) => setState(() => _isBidirectional = v),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _labelCtrl,
                  decoration: const InputDecoration(
                    labelText: '关系标签 *',
                    hintText: '例如：商业合伙、上下级、竞争对手、师徒、亲属',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入关系标签' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: '利益关系详述',
                    hintText: '二人之间的利益绑定、资源交换、潜在矛盾或制衡关系…',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '关系极性',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: InterestTone.values.map((t) {
                    final active = t == _tone;
                    final c = p.colorForTone(t);
                    return ChoiceChip(
                      label: Text(t.label.split(' · ').first),
                      selected: active,
                      showCheckmark: false,
                      selectedColor: c.withValues(alpha: 0.2),
                      side: BorderSide(color: active ? c : p.border),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: active ? c : p.textSecondary,
                      ),
                      onSelected: (_) => setState(() => _tone = t),
                    );
                  }).toList(),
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
                      child: const Text('保存关系'),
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
