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
import 'price_chart_widget.dart';
import 'wardrobe_dialogs.dart';

class WardrobeScreen extends ConsumerStatefulWidget {
  const WardrobeScreen({super.key});

  @override
  ConsumerState<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends ConsumerState<WardrobeScreen> {
  String _selectedCategory = '全部';
  String _search = '';

  Future<void> _addItem(bool openMobileDetail) async {
    final newId = await showWardrobeItemEditorDialog(context, ref);
    if (newId != null) {
      ref.read(selectedWardrobeIdProvider.notifier).select(newId);
      if (openMobileDetail && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _WardrobeDetailScaffold(itemId: newId),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(wardrobeItemsStreamProvider);
    final allPrices = ref.watch(allPriceHistoryStreamProvider).value ?? const [];
    final selectedId = ref.watch(selectedWardrobeIdProvider);
    final p = context.palette;

    return itemsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('加载衣柜失败：$err')),
      data: (items) {
        final priceByItem = <int, List<WardrobePriceHistoryData>>{};
        for (final entry in allPrices) {
          priceByItem.putIfAbsent(entry.itemId, () => []).add(entry);
        }

        final q = _search.trim().toLowerCase();
        final filtered = items.where((item) {
          if (_selectedCategory != '全部' && item.category != _selectedCategory) {
            return false;
          }
          if (q.isEmpty) return true;
          return item.name.toLowerCase().contains(q) ||
              item.description.toLowerCase().contains(q) ||
              item.category.toLowerCase().contains(q);
        }).toList();

        WardrobeItem? activeItem;
        if (filtered.isNotEmpty) {
          activeItem = filtered.cast<WardrobeItem?>().firstWhere(
                (item) => item?.id == selectedId,
                orElse: () => filtered.first,
              );
        }

        double totalValuation = 0;
        for (final item in items) {
          final history = priceByItem[item.id];
          if (history != null && history.isNotEmpty) {
            totalValuation += history.last.price;
          }
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSplit = constraints.maxWidth >= 860;
            final topInset = isSplit ? 0.0 : MediaQuery.paddingOf(context).top;
            final hPad = isSplit ? 18.0 : 20.0;

            final galleryPane = CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      isSplit ? 22 : topInset + 10,
                      hPad,
                      12,
                    ),
                    child: Row(
                      children: [
                        if (isSplit) ...[
                          Text('衣柜',
                              style: Theme.of(context).textTheme.displaySmall),
                          const SizedBox(width: 12),
                        ],
                        if (totalValuation > 0)
                          ArchiveCodeTag(
                            code: '估值 ¥${totalValuation.toStringAsFixed(0)}',
                            accent: true,
                          ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: () => _addItem(!isSplit),
                          icon: const Icon(LucideIcons.plus, size: 16),
                          label: const Text('录入单品'),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: hPad),
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: '搜索衣物名称、面料或描述',
                        prefixIcon: Icon(LucideIcons.search, size: 17),
                        isDense: true,
                      ),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: hPad),
                      children: [
                        for (final cat in ['全部', ...wardrobeCategories])
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: AppleFilterPill(
                              label: cat,
                              selected: _selectedCategory == cat,
                              onTap: () =>
                                  setState(() => _selectedCategory = cat),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ArchiveEmptyState(
                      icon: LucideIcons.shirt,
                      title: '衣柜为空',
                      subtitle: '录入衣物照片、初次穿着日期与价格走势。',
                      actionLabel: '录入单品',
                      onAction: () => _addItem(!isSplit),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      2,
                      hPad,
                      isSplit ? 28 : 110,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: isSplit ? 245 : 220,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.78,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = filtered[index];
                          final history = priceByItem[item.id] ?? const [];
                          final selected = item.id == activeItem?.id;
                          return _WardrobeCard(
                            item: item,
                            priceHistory: history,
                            selected: selected && isSplit,
                            onTap: () {
                              ref
                                  .read(selectedWardrobeIdProvider.notifier)
                                  .select(item.id);
                              if (!isSplit) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        _WardrobeDetailScaffold(itemId: item.id),
                                  ),
                                );
                              }
                            },
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),
                  ),
              ],
            );

            if (!isSplit) return galleryPane;

            return Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(color: p.border, width: 0.7),
                      ),
                    ),
                    child: galleryPane,
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: activeItem == null
                      ? ArchiveEmptyState(
                          icon: LucideIcons.shirt,
                          title: '选择一件单品',
                          subtitle: '查看初次穿着天数、描述与价格波动曲线。',
                          actionLabel: '录入单品',
                          onAction: () => _addItem(false),
                        )
                      : _WardrobeDetailPanel(
                          key: ValueKey(activeItem.id),
                          item: activeItem,
                          onDeleted: () => ref
                              .read(selectedWardrobeIdProvider.notifier)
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

class _WardrobeCard extends StatelessWidget {
  const _WardrobeCard({
    required this.item,
    required this.priceHistory,
    required this.selected,
    required this.onTap,
  });

  final WardrobeItem item;
  final List<WardrobePriceHistoryData> priceHistory;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final latestPrice =
        priceHistory.isNotEmpty ? priceHistory.last.price : null;
    final firstPrice =
        priceHistory.length >= 2 ? priceHistory.first.price : null;
    final deltaPct = (latestPrice != null && firstPrice != null && firstPrice > 0)
        ? ((latestPrice - firstPrice) / firstPrice) * 100
        : null;
    final daysWorn = item.firstWornDate != null
        ? DateTime.now().difference(item.firstWornDate!).inDays
        : null;

    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(38),
      side: BorderSide(
        color: selected ? p.primaryAction : p.border,
        width: selected ? 1.5 : 1,
      ),
    );

    return AppleTapScale(
      pressedScale: 0.97,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: ShapeDecoration(
          color: p.surface,
          shape: shape,
          shadows: p.cardShadow,
        ),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: shape),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StoredPhotoBox(
                    photoData: item.imageData,
                    borderRadius: 0,
                    fallbackIcon: LucideIcons.shirt,
                    fallbackLabel: item.category,
                  ),
                  if (deltaPct != null)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: AppleLiquidGlass(
                        variant: LiquidGlassVariant.clear,
                        darkMediaScrim: item.imageData != null,
                        borderRadius: 999,
                        useSquircle: false,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        child: Text(
                          '${deltaPct >= 0 ? "+" : ""}${deltaPct.toStringAsFixed(1)}%',
                          style: context.monoStyle.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: item.imageData != null
                                ? Colors.white
                                : (deltaPct > 0
                                    ? p.toneConflict
                                    : (deltaPct < 0
                                        ? p.toneAlly
                                        : p.textSecondary)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 11, 13, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Text(
                        latestPrice != null
                            ? '¥${latestPrice.toStringAsFixed(0)}'
                            : '未录价格',
                        style: context.monoStyle.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (daysWorn != null && daysWorn >= 0)
                        Text(
                          '$daysWorn 天',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                    ],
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

class _WardrobeDetailScaffold extends ConsumerWidget {
  const _WardrobeDetailScaffold({required this.itemId});

  final int itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(wardrobeItemsStreamProvider).value ?? const [];
    final item = items.cast<WardrobeItem?>().firstWhere(
          (i) => i?.id == itemId,
          orElse: () => null,
        );
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('衣柜单品')),
        body: const Center(child: Text('该单品已删除')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(item.name)),
      body: _WardrobeDetailPanel(
        item: item,
        onDeleted: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _WardrobeDetailPanel extends ConsumerWidget {
  const _WardrobeDetailPanel({
    super.key,
    required this.item,
    required this.onDeleted,
  });

  final WardrobeItem item;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final prices =
        ref.watch(itemPriceHistoryStreamProvider(item.id)).value ?? const [];
    final dateFmt = DateFormat('yyyy.MM.dd');
    final daysWorn = item.firstWornDate != null
        ? DateTime.now().difference(item.firstWornDate!).inDays
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppleBentoCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 128,
                          height: 148,
                          child: StoredPhotoBox(
                            photoData: item.imageData,
                            borderRadius: 14,
                            fallbackIcon: LucideIcons.shirt,
                            fallbackLabel: '暂无照片',
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ArchiveCodeTag(code: item.category, accent: true),
                              const SizedBox(height: 10),
                              Text(
                                item.name,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(LucideIcons.calendar,
                                        size: 14, color: p.textSecondary),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      item.firstWornDate != null
                                          ? '初次穿着 ${dateFmt.format(item.firstWornDate!)}${daysWorn != null && daysWorn >= 0 ? " · 已陪伴 $daysWorn 天" : ""}'
                                          : '初次穿着日期未设定',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton(
                                    onPressed: () =>
                                        showWardrobeItemEditorDialog(
                                      context,
                                      ref,
                                      existing: item,
                                    ),
                                    child: const Text('编辑单品'),
                                  ),
                                  IconButton(
                                    tooltip: '删除单品',
                                    onPressed: () async {
                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('删除衣柜单品？'),
                                          content: Text(
                                            '确定删除「${item.name}」及其价格历史吗？',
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
                                            .deleteWardrobeItem(item.id);
                                        onDeleted();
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
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          item.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 26),
              DossierSectionHeader(
                code: '',
                title: '价格浮动 (${prices.length})',
                trailing: FilledButton.icon(
                  onPressed: () => showAddPricePointDialog(
                    context,
                    ref,
                    itemId: item.id,
                    itemName: item.name,
                  ),
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text('记录价格'),
                ),
              ),
              const SizedBox(height: 12),
              PriceFluctuationChart(points: prices),
              const SizedBox(height: 14),
              if (prices.isNotEmpty)
                AppleBentoCard(
                  padding: EdgeInsets.zero,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: prices.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, indent: 18, color: p.border),
                    itemBuilder: (context, index) {
                      final reversedIndex = prices.length - 1 - index;
                      final entry = prices[reversedIndex];
                      final prev =
                          reversedIndex > 0 ? prices[reversedIndex - 1] : null;
                      final diff =
                          prev != null ? entry.price - prev.price : null;

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 2),
                        leading: Text(
                          dateFmt.format(entry.recordedAt),
                          style: TextStyle(fontSize: 12.5, color: p.textMuted),
                        ),
                        title: Row(
                          children: [
                            Text(
                              '${entry.currency}${entry.price.toStringAsFixed(2)}',
                              style: context.monoStyle.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            if (diff != null && diff != 0) ...[
                              const SizedBox(width: 8),
                              Text(
                                '${diff > 0 ? "+" : ""}${diff.toStringAsFixed(0)}',
                                style: context.monoStyle.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: diff > 0 ? p.toneConflict : p.toneAlly,
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: entry.note.isNotEmpty
                            ? Text(
                                entry.note,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textSecondary,
                                ),
                              )
                            : null,
                        trailing: IconButton(
                          onPressed: () => ref
                              .read(databaseProvider)
                              .deletePricePoint(entry.id),
                          icon: Icon(LucideIcons.x,
                              size: 16, color: p.textMuted),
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
