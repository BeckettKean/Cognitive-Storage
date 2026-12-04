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

/// Manage Custom Asset Categories (Add / Delete)
Future<void> showManageAssetCategoriesDialog(
  BuildContext context,
  WidgetRef ref,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _ManageAssetCategoriesDialog(),
  );
}

class _ManageAssetCategoriesDialog extends ConsumerStatefulWidget {
  const _ManageAssetCategoriesDialog();

  @override
  ConsumerState<_ManageAssetCategoriesDialog> createState() =>
      _ManageAssetCategoriesDialogState();
}

class _ManageAssetCategoriesDialogState
    extends ConsumerState<_ManageAssetCategoriesDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _ctrl.text.trim();
    if (name.isEmpty) return;
    await ref
        .read(databaseProvider)
        .upsertAssetCategory(AssetCategoriesCompanion.insert(name: name));
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cats = ref.watch(assetCategoriesStreamProvider).value ?? const [];

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const ArchiveCodeTag(code: 'CATEGORIES', accent: true),
                  const SizedBox(width: 10),
                  Text('自定义资产类型',
                      style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: (_) => _add(),
                      decoration: const InputDecoration(
                        hintText: '输入新类型，如：摄影器材、乐器、收藏品…',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _add,
                    child: const Text('添加'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(
                child: cats.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text('暂无类型，请先添加一个资产分类。',
                            style: TextStyle(color: p.textMuted)),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: cats.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: p.border),
                        itemBuilder: (context, index) {
                          final c = cats[index];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(LucideIcons.tag,
                                size: 17, color: p.accentGold),
                            title: Text(c.name,
                                style: const TextStyle(fontSize: 13.5)),
                            trailing: IconButton(
                              tooltip: '删除分类',
                              onPressed: () => ref
                                  .read(databaseProvider)
                                  .deleteAssetCategory(c.id),
                              icon: Icon(LucideIcons.trash2,
                                  size: 16, color: p.toneConflict),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Add or Edit an Asset
Future<int?> showAssetEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  required List<AssetCategory> categories,
  Asset? existing,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _AssetEditorDialog(
      categories: categories,
      existing: existing,
    ),
  );
}

class _AssetEditorDialog extends ConsumerStatefulWidget {
  const _AssetEditorDialog({
    required this.categories,
    this.existing,
  });

  final List<AssetCategory> categories;
  final Asset? existing;

  @override
  ConsumerState<_AssetEditorDialog> createState() => _AssetEditorDialogState();
}

class _AssetEditorDialogState extends ConsumerState<_AssetEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _purchaseCtrl;
  late TextEditingController _resaleCtrl;
  late TextEditingController _descCtrl;
  int? _categoryId;
  DateTime? _purchaseDate;
  String? _imageData;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _purchaseCtrl = TextEditingController(
      text: e != null ? e.purchasePrice.toStringAsFixed(0) : '',
    );
    _resaleCtrl = TextEditingController(
      text: e != null ? e.resaleValue.toStringAsFixed(0) : '',
    );
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _categoryId = e?.categoryId ??
        (widget.categories.isNotEmpty ? widget.categories.first.id : null);
    _purchaseDate = e?.purchaseDate ?? DateTime.now();
    _imageData = e?.imageData;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _purchaseCtrl.dispose();
    _resaleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final uri = await MediaStorage.pickImageAsDataUri();
    if (uri != null && mounted) setState(() => _imageData = uri);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final db = ref.read(databaseProvider);
    final now = DateTime.now();
    final e = widget.existing;
    final id = await db.upsertAsset(
      AssetsCompanion(
        id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
        categoryId: drift.Value(_categoryId),
        name: drift.Value(_nameCtrl.text.trim()),
        imageData: drift.Value(_imageData),
        purchasePrice:
            drift.Value(double.tryParse(_purchaseCtrl.text.trim()) ?? 0),
        resaleValue: drift.Value(double.tryParse(_resaleCtrl.text.trim()) ?? 0),
        purchaseDate: drift.Value(_purchaseDate),
        description: drift.Value(_descCtrl.text.trim()),
        createdAt: e != null ? drift.Value(e.createdAt) : drift.Value(now),
        updatedAt: drift.Value(now),
      ),
    );
    if (mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dateFmt = DateFormat('yyyy.MM.dd');
    final validCatId = widget.categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 720),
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
                      code: widget.existing == null ? 'NEW ASSET' : 'EDIT ASSET',
                      accent: true,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '录入资产档案' : '编辑资产档案',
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
                      GestureDetector(
                        onTap: _pickImage,
                        child: SizedBox(
                          height: 162,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              StoredPhotoBox(
                                photoData: _imageData,
                                fallbackIcon: LucideIcons.imagePlus,
                                fallbackLabel: '点击上传资产实物图片',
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
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: '资产名称 *',
                                hintText: '例如：MacBook Pro、索尼降噪耳机',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? '请输入资产名称'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<int?>(
                              initialValue: validCatId,
                              decoration:
                                  const InputDecoration(labelText: '资产类型'),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('未分类'),
                                ),
                                ...widget.categories.map(
                                  (c) => DropdownMenuItem<int?>(
                                    value: c.id,
                                    child: Text(
                                      c.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (v) => setState(() => _categoryId = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _purchaseCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: '购买价 (¥) *',
                                hintText: '例如：9999',
                              ),
                              validator: (v) {
                                final n = double.tryParse(v?.trim() ?? '');
                                return (n == null || n < 0) ? '请输入有效金额' : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _resaleCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: '二手估价 (¥) *',
                                hintText: '例如：6800',
                              ),
                              validator: (v) {
                                final n = double.tryParse(v?.trim() ?? '');
                                return (n == null || n < 0) ? '请输入有效估价' : null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _purchaseDate ?? DateTime.now(),
                            firstDate: DateTime(1990),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setState(() => _purchaseDate = picked);
                          }
                        },
                        icon: const Icon(LucideIcons.calendar,
                            size: 15),
                        label: Text(
                          _purchaseDate != null
                              ? '购入日期：${dateFmt.format(_purchaseDate!)}'
                              : '选择购入日期',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descCtrl,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: '详细说明（配置、序列号、成色、购买渠道）',
                          hintText: '记录关键参数、保修信息、使用体验与估值依据…',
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
                      child: Text(widget.existing == null ? '录入资产' : '保存修改'),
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

/// Add or Edit an Owned Book
Future<int?> showBookEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  Book? existing,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _BookEditorDialog(existing: existing),
  );
}

class _BookEditorDialog extends ConsumerStatefulWidget {
  const _BookEditorDialog({this.existing});

  final Book? existing;

  @override
  ConsumerState<_BookEditorDialog> createState() => _BookEditorDialogState();
}

class _BookEditorDialogState extends ConsumerState<_BookEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _authorCtrl;
  late TextEditingController _totalPagesCtrl;
  late TextEditingController _readPagesCtrl;
  late TextEditingController _summaryCtrl;
  String? _coverData;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _authorCtrl = TextEditingController(text: e?.author ?? '');
    _totalPagesCtrl =
        TextEditingController(text: e != null ? '${e.totalPages}' : '300');
    _readPagesCtrl =
        TextEditingController(text: e != null ? '${e.readPages}' : '0');
    _summaryCtrl = TextEditingController(text: e?.summary ?? '');
    _coverData = e?.coverData;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _totalPagesCtrl.dispose();
    _readPagesCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final total = int.parse(_totalPagesCtrl.text.trim());
    final read = int.parse(_readPagesCtrl.text.trim()).clamp(0, total);
    final e = widget.existing;
    final now = DateTime.now();

    final id = await ref.read(databaseProvider).upsertBook(
          BooksCompanion(
            id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
            title: drift.Value(_titleCtrl.text.trim()),
            author: drift.Value(_authorCtrl.text.trim()),
            coverData: drift.Value(_coverData),
            totalPages: drift.Value(total),
            readPages: drift.Value(read),
            summary: drift.Value(_summaryCtrl.text.trim()),
            createdAt: e != null ? drift.Value(e.createdAt) : drift.Value(now),
            updatedAt: drift.Value(now),
          ),
        );
    if (mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = int.tryParse(_totalPagesCtrl.text.trim()) ?? 0;
    final read = int.tryParse(_readPagesCtrl.text.trim()) ?? 0;
    final pct = total > 0 ? ((read / total) * 100).clamp(0.0, 100.0) : 0.0;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 680),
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
                      code: widget.existing == null ? 'NEW BOOK' : 'EDIT BOOK',
                      accent: true,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.existing == null ? '添加藏书' : '编辑藏书信息',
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final uri = await MediaStorage.pickImageAsDataUri();
                              if (uri != null && mounted) {
                                setState(() => _coverData = uri);
                              }
                            },
                            child: SizedBox(
                              width: 96,
                              height: 132,
                              child: StoredPhotoBox(
                                photoData: _coverData,
                                fallbackIcon: LucideIcons.bookOpen,
                                fallbackLabel: '封面',
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: _titleCtrl,
                                  decoration: const InputDecoration(
                                    labelText: '书名 *',
                                    hintText: '例如：思考，快与慢',
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? '请输入书名'
                                          : null,
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _authorCtrl,
                                  decoration: const InputDecoration(
                                    labelText: '作者',
                                    hintText: '例如：丹尼尔·卡尼曼',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _totalPagesCtrl,
                              onChanged: (_) => setState(() {}),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: '全书总页数 *',
                              ),
                              validator: (v) {
                                final n = int.tryParse(v?.trim() ?? '');
                                return (n == null || n <= 0) ? '请输入正整数' : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _readPagesCtrl,
                              onChanged: (_) => setState(() {}),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: '已阅读页数 *',
                              ),
                              validator: (v) {
                                final n = int.tryParse(v?.trim() ?? '');
                                return (n == null || n < 0) ? '请输入页数' : null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '折算阅读进度：${pct.toStringAsFixed(1)}%',
                        style: context.monoStyle.copyWith(
                          color: p.accentGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _summaryCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: '书籍简介 / 收藏备注',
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
                      child: const Text('保存藏书'),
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

/// Quick Reading Progress Update Dialog
Future<void> showUpdateReadingProgressDialog(
  BuildContext context,
  WidgetRef ref,
  Book book,
) {
  final ctrl = TextEditingController(text: '${book.readPages}');
  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        final read = (int.tryParse(ctrl.text.trim()) ?? book.readPages)
            .clamp(0, book.totalPages);
        final pct = book.totalPages > 0 ? (read / book.totalPages * 100) : 0.0;
        return AlertDialog(
          title: Text('更新阅读进度 · ${book.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                onChanged: (_) => setLocal(() {}),
                decoration: InputDecoration(
                  labelText: '已阅读页数（共 ${book.totalPages} 页）',
                  suffixText: '${pct.toStringAsFixed(1)}%',
                ),
              ),
              const SizedBox(height: 12),
              Slider(
                value: read.toDouble(),
                min: 0,
                max: book.totalPages.toDouble(),
                onChanged: (v) {
                  ctrl.text = v.round().toString();
                  setLocal(() {});
                },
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
                final val = (int.tryParse(ctrl.text.trim()) ?? book.readPages)
                    .clamp(0, book.totalPages);
                await ref
                    .read(databaseProvider)
                    .updateBookProgress(book.id, val);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('更新进度'),
            ),
          ],
        );
      },
    ),
  );
}

/// Add or Edit a Book Reading Note with Chapter & Page Locator
Future<void> showBookNoteEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  required int bookId,
  required String bookTitle,
  BookNote? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _BookNoteEditorDialog(
      bookId: bookId,
      bookTitle: bookTitle,
      existing: existing,
    ),
  );
}

class _BookNoteEditorDialog extends ConsumerStatefulWidget {
  const _BookNoteEditorDialog({
    required this.bookId,
    required this.bookTitle,
    this.existing,
  });

  final int bookId;
  final String bookTitle;
  final BookNote? existing;

  @override
  ConsumerState<_BookNoteEditorDialog> createState() =>
      _BookNoteEditorDialogState();
}

class _BookNoteEditorDialogState extends ConsumerState<_BookNoteEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _chapterCtrl;
  late TextEditingController _pageCtrl;
  late TextEditingController _quoteCtrl;
  late TextEditingController _contentCtrl;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _chapterCtrl = TextEditingController(text: e?.chapter ?? '');
    _pageCtrl = TextEditingController(text: e?.pageRef ?? '');
    _quoteCtrl = TextEditingController(text: e?.quote ?? '');
    _contentCtrl = TextEditingController(text: e?.content ?? '');
  }

  @override
  void dispose() {
    _chapterCtrl.dispose();
    _pageCtrl.dispose();
    _quoteCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final e = widget.existing;
    final now = DateTime.now();
    await ref.read(databaseProvider).upsertBookNote(
          BookNotesCompanion(
            id: e != null ? drift.Value(e.id) : const drift.Value.absent(),
            bookId: drift.Value(widget.bookId),
            chapter: drift.Value(_chapterCtrl.text.trim()),
            pageRef: drift.Value(_pageCtrl.text.trim()),
            quote: drift.Value(_quoteCtrl.text.trim()),
            content: drift.Value(_contentCtrl.text.trim()),
            createdAt: e != null ? drift.Value(e.createdAt) : drift.Value(now),
            updatedAt: drift.Value(now),
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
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
                    const ArchiveCodeTag(code: 'BOOK NOTE', accent: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '《${widget.bookTitle}》读书笔记',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _chapterCtrl,
                        decoration: const InputDecoration(
                          labelText: '所在章节（方便日后溯源）',
                          hintText: '例如：第 11 章 · 锚定效应',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _pageCtrl,
                        decoration: const InputDecoration(
                          labelText: '原书页码',
                          hintText: '例如：P.106',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quoteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '原文摘录（可选）',
                    hintText: '摘抄书中触发思考的原句…',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contentCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: '我的笔记与批注 *',
                    hintText: '写下你的理解、反驳、推演或与现实事件的联系…',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入笔记内容' : null,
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
                      onPressed: _submit,
                      child: const Text('保存读书笔记'),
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
