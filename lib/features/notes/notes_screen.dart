import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';

const _noteCategories = ['全部', '观察', '推理', '备忘', '方法论', '灵感'];

List<String> _parseTags(String tagsJson) {
  try {
    final decoded = jsonDecode(tagsJson);
    if (decoded is List) {
      return decoded.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
  } catch (_) {}
  return const [];
}

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String _selectedCategory = '全部';
  String _search = '';

  Future<void> _createAndSelectNote({required bool openMobilePage}) async {
    final db = ref.read(databaseProvider);
    final newId = await db.createNote(
      title: '',
      content: '',
      category: _selectedCategory == '全部' ? '观察' : _selectedCategory,
    );
    ref.read(selectedNoteIdProvider.notifier).select(newId);
    if (openMobilePage && mounted) {
      Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (_) => _NoteEditorScaffold(noteId: newId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(notesStreamProvider);
    final selectedId = ref.watch(selectedNoteIdProvider);
    final p = context.palette;

    return notesAsync.when(
      loading: () => const Center(child: CupertinoActivityIndicator(radius: 12)),
      error: (err, _) => Center(child: Text('加载笔记失败：$err')),
      data: (allNotes) {
        final q = _search.trim().toLowerCase();
        final filtered = allNotes.where((n) {
          final catOk =
              _selectedCategory == '全部' || n.category == _selectedCategory;
          if (!catOk) return false;
          if (q.isEmpty) return true;
          return n.title.toLowerCase().contains(q) ||
              n.content.toLowerCase().contains(q) ||
              n.tagsJson.toLowerCase().contains(q);
        }).toList();

        Note? activeNote;
        if (filtered.isNotEmpty) {
          activeNote = filtered.cast<Note?>().firstWhere(
                (n) => n?.id == selectedId,
                orElse: () => filtered.first,
              );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSplit = constraints.maxWidth >= 780;

            final listPane = _NotesListPane(
              notes: filtered,
              selectedId: activeNote?.id,
              selectedCategory: _selectedCategory,
              onCategoryChanged: (c) => setState(() => _selectedCategory = c),
              onSearchChanged: (s) => setState(() => _search = s),
              onNewNote: () => _createAndSelectNote(openMobilePage: !isSplit),
              onSelectNote: (note) {
                ref.read(selectedNoteIdProvider.notifier).select(note.id);
                if (!isSplit) {
                  Navigator.of(context).push(
                    CupertinoPageRoute(
                      builder: (_) => _NoteEditorScaffold(noteId: note.id),
                    ),
                  );
                }
              },
              onDeleteNote: (note) => _confirmDelete(context, ref, note),
            );

            if (!isSplit) return listPane;

            return Row(
              children: [
                SizedBox(
                  width: 340,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.canvas,
                      border:
                          Border(right: BorderSide(color: p.border, width: 0.7)),
                    ),
                    child: listPane,
                  ),
                ),
                Expanded(
                  child: Container(
                    color: p.surface,
                    child: activeNote == null
                        ? ArchiveEmptyState(
                            icon: LucideIcons.fileText,
                            title: '暂无笔记',
                            subtitle: '写下转瞬即逝的灵感、观察与推理，随时检索回溯。',
                            actionLabel: '新建笔记',
                            onAction: () =>
                                _createAndSelectNote(openMobilePage: false),
                          )
                        : _NoteEditorView(
                            key: ValueKey(activeNote.id),
                            note: activeNote,
                            onDelete: () =>
                                _confirmDelete(context, ref, activeNote!),
                          ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Note note,
) async {
  final ok = await showAppleConfirmDialog(
    context,
    title: '删除这条笔记？',
    content: '确定删除「${note.title.isEmpty ? "无标题笔记" : note.title}」吗？',
    confirmLabel: '删除',
    isDestructive: true,
  );
  if (ok) {
    await ref.read(databaseProvider).deleteNote(note.id);
    if (ref.read(selectedNoteIdProvider) == note.id) {
      ref.read(selectedNoteIdProvider.notifier).select(null);
    }
  }
}

class _NotesListPane extends StatelessWidget {
  const _NotesListPane({
    required this.notes,
    required this.selectedId,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.onSearchChanged,
    required this.onNewNote,
    required this.onSelectNote,
    required this.onDeleteNote,
  });

  final List<Note> notes;
  final int? selectedId;
  final String selectedCategory;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onNewNote;
  final ValueChanged<Note> onSelectNote;
  final ValueChanged<Note> onDeleteNote;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dateFmt = DateFormat('M月d日');
    final isDesktop = MediaQuery.sizeOf(context).width >= 860;
    final topInset = isDesktop ? 0.0 : MediaQuery.paddingOf(context).top;
    final hPad = isDesktop ? 16.0 : 20.0;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isDesktop ? 22 : topInset + 6,
              hPad,
              14,
            ),
            child: AppleLargeTitleHeader(
              title: '笔记',
              subtitle: '共 ${notes.length} 条记录',
              trailing: AppleGlassIconButton(
                icon: LucideIcons.squarePen,
                tooltip: '新建笔记',
                iconColor: p.primaryAction,
                onTap: onNewNote,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: AppleSearchField(
              hintText: '搜索笔记',
              onChanged: onSearchChanged,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: hPad),
              itemCount: _noteCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, index) {
                final cat = _noteCategories[index];
                return AppleFilterPill(
                  label: cat,
                  selected: cat == selectedCategory,
                  onTap: () => onCategoryChanged(cat),
                );
              },
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 14)),
        if (notes.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: ArchiveEmptyState(
              icon: LucideIcons.penLine,
              title: '暂无匹配笔记',
              subtitle: '轻点右上角「新建」记下想法或观察。',
              actionLabel: '新建笔记',
              onAction: onNewNote,
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              0,
              hPad,
              isDesktop ? 24 : 114,
            ),
            sliver: SliverToBoxAdapter(
              child: AppleGroupedSection(
                dividerIndent: 16,
                children: [
                  for (final note in notes)
                    Builder(
                      builder: (context) {
                        final selected = isDesktop && note.id == selectedId;
                        final tags = _parseTags(note.tagsJson);
                        final preview = note.content.replaceAll('\n', ' ').trim();
                        return AppleTapScale(
                          semanticsLabel: note.title.trim().isEmpty
                              ? '无标题笔记'
                              : note.title.trim(),
                          pressedScale: 0.99,
                          onTap: () => onSelectNote(note),
                          child: AnimatedContainer(
                            duration: context.reduceMotion
                                ? Duration.zero
                                : AppleMotion.fast,
                            color: selected
                                ? p.primaryAction.withValues(
                                    alpha: p.isDark ? 0.16 : 0.08,
                                  )
                                : Colors.transparent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (note.isPinned) ...[
                                            const Icon(
                                              LucideIcons.pin,
                                              size: 13,
                                              color: Color(0xFFFF9500),
                                            ),
                                            const SizedBox(width: 5),
                                          ],
                                          Expanded(
                                            child: Text(
                                              note.title.trim().isEmpty
                                                  ? '无标题笔记'
                                                  : note.title.trim(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: -0.25,
                                                color: p.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          AppleTapScale(
                                            semanticsLabel: '删除笔记',
                                            pressedScale: 0.88,
                                            onTap: () => onDeleteNote(note),
                                            child: Padding(
                                              padding: const EdgeInsets.all(4),
                                              child: Icon(
                                                LucideIcons.trash2,
                                                size: 15,
                                                color: p.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            dateFmt.format(note.updatedAt),
                                            style: context.monoStyle.copyWith(
                                              fontSize: 13,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              preview.isEmpty
                                                  ? '暂无正文内容'
                                                  : preview,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                color: p.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 7),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          ArchiveCodeTag(
                                            code: note.category,
                                            accent: selected,
                                          ),
                                          ...tags.take(3).map(
                                                (tag) => ArchiveCodeTag(
                                                  code: '#$tag',
                                                ),
                                              ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  LucideIcons.chevronRight,
                                  size: 16,
                                  color: p.textMuted.withValues(alpha: 0.65),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _NoteEditorScaffold extends ConsumerWidget {
  const _NoteEditorScaffold({required this.noteId});

  final int noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesStreamProvider).value ?? const [];
    final note = notes.cast<Note?>().firstWhere(
          (n) => n?.id == noteId,
          orElse: () => null,
        );
    if (note == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('笔记')),
        body: const Center(child: Text('该笔记已删除')),
      );
    }
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: AppBar(
        backgroundColor: context.palette.surface,
        title: const Text('编辑笔记'),
      ),
      body: _NoteEditorView(
        key: ValueKey(note.id),
        note: note,
        onDelete: () async {
          await _confirmDelete(context, ref, note);
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}

class _NoteEditorView extends ConsumerStatefulWidget {
  const _NoteEditorView({
    super.key,
    required this.note,
    required this.onDelete,
  });

  final Note note;
  final VoidCallback onDelete;

  @override
  ConsumerState<_NoteEditorView> createState() => _NoteEditorViewState();
}

class _NoteEditorViewState extends ConsumerState<_NoteEditorView> {
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;
  late TextEditingController _tagsCtrl;
  late String _category;
  late bool _isPinned;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.note.title);
    _contentCtrl = TextEditingController(text: widget.note.content);
    _tagsCtrl =
        TextEditingController(text: _parseTags(widget.note.tagsJson).join(', '));
    _category = widget.note.category;
    _isPinned = widget.note.isPinned;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save({bool showToast = false}) async {
    final tags = _tagsCtrl.text
        .split(RegExp(r'[,，\s]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final updated = widget.note.copyWith(
      title: _titleCtrl.text.trim(),
      content: _contentCtrl.text,
      category: _category,
      tagsJson: jsonEncode(tags),
      isPinned: _isPinned,
    );
    await ref.read(databaseProvider).updateNote(updated);
    if (!mounted) return;
    setState(() => _dirty = false);
    if (showToast) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已保存'),
          duration: Duration(milliseconds: 1100),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dateFmt = DateFormat('yyyy年M月d日 HH:mm');
    final charCount = _contentCtrl.text.trim().length;

    return Column(
      children: [
        // Minimal translucent Apple Notes toolbar
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 24, 10),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value:
                        _noteCategories.contains(_category) ? _category : '观察',
                    dropdownColor: p.surface,
                    isDense: true,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                    items: _noteCategories
                        .where((c) => c != '全部')
                        .map(
                          (c) => DropdownMenuItem(value: c, child: Text(c)),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _category = v;
                          _dirty = true;
                        });
                        _save();
                      }
                    },
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: _isPinned ? '取消置顶' : '置顶',
                onPressed: () {
                  setState(() {
                    _isPinned = !_isPinned;
                    _dirty = true;
                  });
                  _save();
                },
                icon: Icon(
                  _isPinned
                      ? LucideIcons.pin
                      : LucideIcons.pin,
                  size: 19,
                  color: _isPinned ? const Color(0xFFFF9500) : p.textSecondary,
                ),
              ),
              IconButton(
                tooltip: '删除笔记',
                onPressed: widget.onDelete,
                icon: Icon(LucideIcons.trash2,
                    size: 19, color: p.textSecondary),
              ),
              const SizedBox(width: 4),
              ApplePlainAction(
                label: _dirty ? '完成' : '已保存',
                bold: _dirty,
                onTap: () => _save(showToast: true),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(44, 10, 44, 48),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        '${dateFmt.format(widget.note.updatedAt)} · $charCount 字',
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _titleCtrl,
                      onChanged: (_) => setState(() => _dirty = true),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontSize: 27,
                          ),
                      decoration: const InputDecoration(
                        hintText: '标题',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(LucideIcons.tag, size: 15, color: p.textMuted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _tagsCtrl,
                            onChanged: (_) => setState(() => _dirty = true),
                            style: TextStyle(
                              fontSize: 13,
                              color: p.accentGold,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: const InputDecoration(
                              hintText: '添加标签（逗号或空格分隔）',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _contentCtrl,
                      onChanged: (_) => setState(() => _dirty = true),
                      maxLines: null,
                      minLines: 16,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 15.5,
                            height: 1.85,
                          ),
                      decoration: const InputDecoration(
                        hintText: '开始记录…',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
