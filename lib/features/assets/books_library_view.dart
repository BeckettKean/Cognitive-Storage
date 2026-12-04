import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_avatar.dart';
import 'asset_dialogs.dart';

class BooksLibraryView extends ConsumerStatefulWidget {
  const BooksLibraryView({super.key});

  @override
  ConsumerState<BooksLibraryView> createState() => _BooksLibraryViewState();
}

class _BooksLibraryViewState extends ConsumerState<BooksLibraryView> {
  String _search = '';

  Future<void> _addBook(bool openMobileDetail) async {
    final newId = await showBookEditorDialog(context, ref);
    if (newId != null) {
      ref.read(selectedBookIdProvider.notifier).select(newId);
      if (openMobileDetail && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _BookDetailScaffold(bookId: newId),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final booksAsync = ref.watch(booksStreamProvider);
    final selectedId = ref.watch(selectedBookIdProvider);
    final p = context.palette;

    return booksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('加载藏书失败：$err')),
      data: (books) {
        final q = _search.trim().toLowerCase();
        final filtered = books.where((b) {
          if (q.isEmpty) return true;
          return b.title.toLowerCase().contains(q) ||
              b.author.toLowerCase().contains(q) ||
              b.summary.toLowerCase().contains(q);
        }).toList();

        Book? activeBook;
        if (filtered.isNotEmpty) {
          activeBook = filtered.cast<Book?>().firstWhere(
                (b) => b?.id == selectedId,
                orElse: () => filtered.first,
              );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSplit = constraints.maxWidth >= 820;

            final listPane = Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: (v) => setState(() => _search = v),
                          decoration: const InputDecoration(
                            hintText: '搜索书名、作者',
                            prefixIcon: Icon(LucideIcons.search, size: 18),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () => _addBook(!isSplit),
                        icon: const Icon(LucideIcons.plus, size: 17),
                        label: const Text('添藏书'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? ArchiveEmptyState(
                          icon: LucideIcons.bookOpen,
                          title: '藏书库为空',
                          subtitle: '添加藏书并按章节页码归档读书笔记。',
                          actionLabel: '添加第一本书',
                          onAction: () => _addBook(!isSplit),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(14, 2, 14, 24),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final book = filtered[index];
                            final selected = book.id == activeBook?.id;
                            final ratio = book.totalPages > 0
                                ? (book.readPages / book.totalPages)
                                    .clamp(0.0, 1.0)
                                : 0.0;
                            final pct = (ratio * 100).toStringAsFixed(1);

                            return AppleTapScale(
                              pressedScale: 0.98,
                              onTap: () {
                                ref
                                    .read(selectedBookIdProvider.notifier)
                                    .select(book.id);
                                if (!isSplit) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          _BookDetailScaffold(bookId: book.id),
                                    ),
                                  );
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.all(14),
                                decoration: ShapeDecoration(
                                  color: selected && isSplit
                                      ? p.surface
                                      : p.surfaceElevated.withValues(alpha: 0.65),
                                  shape: ContinuousRectangleBorder(
                                    borderRadius: BorderRadius.circular(32),
                                    side: BorderSide(
                                      color: selected && isSplit
                                          ? p.primaryAction
                                          : p.border,
                                      width: selected && isSplit ? 1.3 : 1,
                                    ),
                                  ),
                                  shadows:
                                      selected && isSplit ? p.cardShadow : null,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 66,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(7),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.1),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: StoredPhotoBox(
                                        photoData: book.coverData,
                                        borderRadius: 7,
                                        fallbackIcon: LucideIcons.bookOpen,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            book.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          if (book.author.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              book.author,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: p.textSecondary,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(999),
                                                  child: LinearProgressIndicator(
                                                    value: ratio,
                                                    minHeight: 5,
                                                    backgroundColor:
                                                        p.surfaceElevated,
                                                    valueColor:
                                                        AlwaysStoppedAnimation(
                                                      ratio >= 1.0
                                                          ? p.toneAlly
                                                          : p.accentGold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '$pct%',
                                                style: context.monoStyle
                                                    .copyWith(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: p.textPrimary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${book.readPages} / ${book.totalPages} 页',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: p.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );

            if (!isSplit) return listPane;

            return Row(
              children: [
                SizedBox(
                  width: 340,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(color: p.border, width: 0.7),
                      ),
                    ),
                    child: listPane,
                  ),
                ),
                Expanded(
                  child: activeBook == null
                      ? ArchiveEmptyState(
                          icon: LucideIcons.bookOpen,
                          title: '选择一本藏书',
                          subtitle: '更新阅读进度并按章节页码归档读书笔记。',
                          actionLabel: '添加藏书',
                          onAction: () => _addBook(false),
                        )
                      : _BookDetailPanel(
                          key: ValueKey(activeBook.id),
                          book: activeBook,
                          onDeleted: () => ref
                              .read(selectedBookIdProvider.notifier)
                              .select(null),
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

class _BookDetailScaffold extends ConsumerWidget {
  const _BookDetailScaffold({required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final books = ref.watch(booksStreamProvider).value ?? const [];
    final book = books.cast<Book?>().firstWhere(
          (b) => b?.id == bookId,
          orElse: () => null,
        );
    if (book == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('藏书详情')),
        body: const Center(child: Text('该藏书已删除')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      body: _BookDetailPanel(
        book: book,
        onDeleted: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _BookDetailPanel extends ConsumerStatefulWidget {
  const _BookDetailPanel({
    super.key,
    required this.book,
    required this.onDeleted,
  });

  final Book book;
  final VoidCallback onDeleted;

  @override
  ConsumerState<_BookDetailPanel> createState() => _BookDetailPanelState();
}

class _BookDetailPanelState extends ConsumerState<_BookDetailPanel> {
  String _noteFilter = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final book = widget.book;
    final notes = ref.watch(bookNotesStreamProvider(book.id)).value ?? const [];
    final ratio = book.totalPages > 0
        ? (book.readPages / book.totalPages).clamp(0.0, 1.0)
        : 0.0;
    final pct = (ratio * 100).toStringAsFixed(1);
    final fmt = DateFormat('yyyy.MM.dd');

    final q = _noteFilter.trim().toLowerCase();
    final filteredNotes = notes.where((n) {
      if (q.isEmpty) return true;
      return n.chapter.toLowerCase().contains(q) ||
          n.pageRef.toLowerCase().contains(q) ||
          n.quote.toLowerCase().contains(q) ||
          n.content.toLowerCase().contains(q);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 6, 28, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppleBentoCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 108,
                          height: 150,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: StoredPhotoBox(
                            photoData: book.coverData,
                            borderRadius: 12,
                            fallbackIcon: LucideIcons.bookOpen,
                            fallbackLabel: '封面',
                          ),
                        ),
                        const SizedBox(width: 22),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ArchiveCodeTag(
                                code: ratio >= 1.0 ? '已读完' : '阅读中',
                                accent: true,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                book.title,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              if (book.author.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  book.author,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '$pct%',
                                    style: context.monoStyle.copyWith(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '已读 ${book.readPages} / 共 ${book.totalPages} 页',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 7,
                                  backgroundColor: p.surfaceElevated,
                                  valueColor: AlwaysStoppedAnimation(
                                    ratio >= 1.0 ? p.toneAlly : p.accentGold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilledButton.icon(
                                    onPressed: () =>
                                        showUpdateReadingProgressDialog(
                                      context,
                                      ref,
                                      book,
                                    ),
                                    icon: const Icon(
                                        LucideIcons.bookmarkCheck,
                                        size: 16),
                                    label: const Text('更新页码'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => showBookEditorDialog(
                                      context,
                                      ref,
                                      existing: book,
                                    ),
                                    child: const Text('编辑'),
                                  ),
                                  IconButton(
                                    tooltip: '删除藏书',
                                    onPressed: () async {
                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('删除这本藏书？'),
                                          content: Text(
                                            '删除《${book.title}》将同步移除其所有读书笔记。',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('取消'),
                                            ),
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: p.toneConflict,
                                              ),
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child: const Text('删除'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (ok == true) {
                                        await ref
                                            .read(databaseProvider)
                                            .deleteBook(book.id);
                                        widget.onDeleted();
                                      }
                                    },
                                    icon: Icon(LucideIcons.trash2,
                                        size: 19, color: p.textMuted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (book.summary.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          book.summary,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 13.5,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),
              DossierSectionHeader(
                code: '',
                title: '读书笔记与原书定位 (${notes.length})',
                trailing: FilledButton.icon(
                  onPressed: () => showBookNoteEditorDialog(
                    context,
                    ref,
                    bookId: book.id,
                    bookTitle: book.title,
                  ),
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text('记笔记'),
                ),
              ),
              const SizedBox(height: 12),
              if (notes.isNotEmpty) ...[
                TextField(
                  onChanged: (v) => setState(() => _noteFilter = v),
                  decoration: const InputDecoration(
                    hintText: '按章节、页码或关键词查找笔记',
                    prefixIcon: Icon(LucideIcons.search, size: 18),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (filteredNotes.isEmpty)
                AppleBentoCard(
                  padding: const EdgeInsets.all(22),
                  child: Text(
                    notes.isEmpty
                        ? '暂无读书笔记。记录时输入章节名与原书页码（如 P.142），日后翻阅原书一秒定位。'
                        : '未找到匹配的笔记。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...filteredNotes.map((note) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppleBentoCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (note.pageRef.isNotEmpty) ...[
                                ArchiveCodeTag(
                                    code: note.pageRef, accent: true),
                                const SizedBox(width: 8),
                              ],
                              if (note.chapter.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    note.chapter,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                )
                              else
                                const Spacer(),
                              Text(
                                fmt.format(note.createdAt),
                                style:
                                    TextStyle(fontSize: 11, color: p.textMuted),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => showBookNoteEditorDialog(
                                  context,
                                  ref,
                                  bookId: book.id,
                                  bookTitle: book.title,
                                  existing: note,
                                ),
                                icon: Icon(LucideIcons.pencil,
                                    size: 16, color: p.textSecondary),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => ref
                                    .read(databaseProvider)
                                    .deleteBookNote(note.id),
                                icon: Icon(LucideIcons.trash2,
                                    size: 16, color: p.textMuted),
                              ),
                            ],
                          ),
                          if (note.quote.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                              decoration: BoxDecoration(
                                color: p.surfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '“${note.quote}”',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontStyle: FontStyle.italic,
                                  color: p.textSecondary,
                                  height: 1.55,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          SelectableText(
                            note.content,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(height: 1.7),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
