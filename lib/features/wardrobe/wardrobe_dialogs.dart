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

const wardrobeCategories = ['外套', '上衣', '下装', '鞋履', '包袋', '配饰', '其他'];

Future<int?> showWardrobeItemEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  WardrobeItem? existing,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _WardrobeItemEditorDialog(existing: existing),
  );
}

class _WardrobeItemEditorDialog extends ConsumerStatefulWidget {
  const _WardrobeItemEditorDialog({this.existing});

  final WardrobeItem? existing;

  @override
  ConsumerState<_WardrobeItemEditorDialog> createState() =>
      _WardrobeItemEditorDialogState();
}

class _WardrobeItemEditorDialogState
    extends ConsumerState<_WardrobeItemEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _initialPriceCtrl;
  late TextEditingController _priceNoteCtrl;
  late String _category;
  DateTime? _firstWornDate;
  String? _imageData;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _initialPriceCtrl = TextEditingController();
    _priceNoteCtrl = TextEditingController(text: '初始记录价');
    _category = (e != null && wardrobeCategories.contains(e.category))
        ? e.category
        : wardrobeCategories.first;
    _firstWornDate = e?.firstWornDate ?? DateTime.now();
    _imageData = e?.imageData;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _initialPriceCtrl.dispose();
    _priceNoteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final uri = await MediaStorage.pickImageAsDataUri();
    if (uri != null && mounted) setState(() => _imageData = uri);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _firstWornDate ?? DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _firstWornDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final db = ref.read(databaseProvider);
    final now = DateTime.now();
    final e = widget.existing;

    final itemId = await db.upsertWardrobeItem(
      WardrobeItemsCompanion(
        id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
        name: drift.Value(_nameCtrl.text.trim()),
        description: drift.Value(_descCtrl.text.trim()),
        category: drift.Value(_category),
        imageData: drift.Value(_imageData),
        firstWornDate: drift.Value(_firstWornDate),
        createdAt: e != null ? drift.Value(e.createdAt) : drift.Value(now),
        updatedAt: drift.Value(now),
      ),
    );

    // If creating new item and an initial price was entered, add first price point
    if (e == null && _initialPriceCtrl.text.trim().isNotEmpty) {
      final parsed = double.tryParse(_initialPriceCtrl.text.trim());
      if (parsed != null) {
        await db.addPricePoint(
          WardrobePriceHistoryCompanion.insert(
            itemId: itemId,
            price: parsed,
            recordedAt: drift.Value(_firstWornDate ?? now),
            note: drift.Value(_priceNoteCtrl.text.trim()),
          ),
        );
      }
    }

    if (mounted) Navigator.of(context).pop(itemId);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dateFmt = DateFormat('yyyy.MM.dd');

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 700),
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
                      code: widget.existing == null ? 'NEW ITEM' : 'EDIT ITEM',
                      accent: true,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '录入衣柜单品' : '编辑衣柜单品',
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
                      // Image selector box
                      GestureDetector(
                        onTap: _pickImage,
                        child: SizedBox(
                          height: 168,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              StoredPhotoBox(
                                photoData: _imageData,
                                fallbackIcon: LucideIcons.imagePlus,
                                fallbackLabel: '点击上传衣物照片（本地安全存储）',
                              ),
                              if (_imageData != null)
                                Positioned(
                                  right: 10,
                                  top: 10,
                                  child: Row(
                                    children: [
                                      FilledButton.tonalIcon(
                                        onPressed: _pickImage,
                                        icon: const Icon(LucideIcons.refreshCw, size: 15),
                                        label: const Text('更换'),
                                      ),
                                      const SizedBox(width: 6),
                                      IconButton.filledTonal(
                                        onPressed: () =>
                                            setState(() => _imageData = null),
                                        icon: const Icon(LucideIcons.trash2,
                                            size: 16),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: '衣物名称 *',
                                hintText: '例如：深炭灰双面羊绒大衣',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? '请输入名称'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _category,
                              decoration: const InputDecoration(labelText: '分类'),
                              items: wardrobeCategories
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _category = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: '描述（面料 / 尺码 / 搭配笔记）',
                          hintText: '记录面料材质、剪裁特点、适用场景或洗护注意事项…',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            '初次穿着日期：',
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(LucideIcons.calendar,
                                size: 15),
                            label: Text(
                              _firstWornDate != null
                                  ? dateFmt.format(_firstWornDate!)
                                  : '选择日期',
                            ),
                          ),
                        ],
                      ),
                      if (widget.existing == null) ...[
                        const SizedBox(height: 16),
                        const DossierSectionHeader(
                          code: 'PRICE',
                          title: '初始价格节点（可选）',
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _initialPriceCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                  labelText: '金额 (¥)',
                                  hintText: '例如：1280',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _priceNoteCtrl,
                                decoration: const InputDecoration(
                                  labelText: '价格备注',
                                  hintText: '如：原价购入 / 大促实付',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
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
                      child: Text(widget.existing == null ? '录入衣柜' : '保存修改'),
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

/// Add a Price Fluctuation entry for an existing Wardrobe Item
Future<void> showAddPricePointDialog(
  BuildContext context,
  WidgetRef ref, {
  required int itemId,
  required String itemName,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AddPricePointDialog(itemId: itemId, itemName: itemName),
  );
}

class _AddPricePointDialog extends ConsumerStatefulWidget {
  const _AddPricePointDialog({
    required this.itemId,
    required this.itemName,
  });

  final int itemId;
  final String itemName;

  @override
  ConsumerState<_AddPricePointDialog> createState() =>
      _AddPricePointDialogState();
}

class _AddPricePointDialogState extends ConsumerState<_AddPricePointDialog> {
  final _formKey = GlobalKey<FormState>();
  final _priceCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _priceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final price = double.parse(_priceCtrl.text.trim());
    await ref.read(databaseProvider).addPricePoint(
          WardrobePriceHistoryCompanion.insert(
            itemId: widget.itemId,
            price: price,
            recordedAt: drift.Value(_date),
            note: drift.Value(_noteCtrl.text.trim()),
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy.MM.dd');
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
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
                    const ArchiveCodeTag(code: 'PRICE LOG', accent: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '记录价格浮动 · ${widget.itemName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '价格 (¥) *',
                    hintText: '例如：2980',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return '请输入价格';
                    if (double.tryParse(v.trim()) == null) return '请输入有效数字';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: '变动说明 / 渠道备注',
                    hintText: '例如：双十一大促、官网涨价、二手行情参考…',
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  icon: const Icon(LucideIcons.calendar, size: 15),
                  label: Text('记录日期：${dateFmt.format(_date)}'),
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
                      child: const Text('添加记录'),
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
