import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_avatar.dart';
import 'asset_dialogs.dart';
import 'books_library_view.dart';

class AssetsScreen extends ConsumerStatefulWidget {
  const AssetsScreen({super.key});

  @override
  ConsumerState<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends ConsumerState<AssetsScreen> {
  int? _categoryFilterId;
  String _search = '';

  Widget _buildHeader(
    BuildContext context, {
    required bool isDesktop,
    required int subTab,
    required List<AssetCategory> categories,
    required int assetsCount,
    required int booksCount,
  }) {
    final topInset = isDesktop ? 0.0 : MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 24 : 20,
        isDesktop ? 22 : topInset + 10,
        isDesktop ? 24 : 20,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isDesktop) ...[
                    Text('资产', style: Theme.of(context).textTheme.displaySmall),
                    const SizedBox(width: 18),
                  ],
                  ArchiveSegmentedTabs<int>(
                    compact: !isDesktop,
                    items: [
                      ArchiveTabItem(
                        value: 0,
                        label: '资产台账 ($assetsCount)',
                      ),
                      ArchiveTabItem(
                        value: 1,
                        label: '藏书与笔记 ($booksCount)',
                      ),
                    ],
                    selected: subTab,
                    onChanged: (v) =>
                        ref.read(assetsSubTabProvider.notifier).select(v),
                  ),
                ],
              ),
              if (subTab == 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          showManageAssetCategoriesDialog(context, ref),
                      child: const Text('管理类型'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () async {
                        final id = await showAssetEditorDialog(
                          context,
                          ref,
                          categories: categories,
                        );
                        if (id != null) {
                          ref.read(selectedAssetIdProvider.notifier).select(id);
                        }
                      },
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('录入资产'),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subTab = ref.watch(assetsSubTabProvider);
    final categories =
        ref.watch(assetCategoriesStreamProvider).value ?? const [];
    final allAssets = ref.watch(assetsStreamProvider).value ?? const [];
    final books = ref.watch(booksStreamProvider).value ?? const [];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 860;
        final header = _buildHeader(
          context,
          isDesktop: isDesktop,
          subTab: subTab,
          categories: categories,
          assetsCount: allAssets.length,
          booksCount: books.length,
        );

        // On mobile, pass header into the CustomScrollView so the ENTIRE page scrolls smoothly!
        if (!isDesktop) {
          return subTab == 1
              ? BooksLibraryView(mobileHeader: header)
              : _AssetsLedgerView(
                  categories: categories,
                  assets: allAssets,
                  categoryFilterId: _categoryFilterId,
                  search: _search,
                  mobileHeader: header,
                  onCategoryFilterChanged: (id) =>
                      setState(() => _categoryFilterId = id),
                  onSearchChanged: (s) => setState(() => _search = s),
                );
        }

        return Column(
          children: [
            header,
            Expanded(
              child: subTab == 1
                  ? const BooksLibraryView()
                  : _AssetsLedgerView(
                      categories: categories,
                      assets: allAssets,
                      categoryFilterId: _categoryFilterId,
                      search: _search,
                      onCategoryFilterChanged: (id) =>
                          setState(() => _categoryFilterId = id),
                      onSearchChanged: (s) => setState(() => _search = s),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _AssetsLedgerView extends ConsumerWidget {
  const _AssetsLedgerView({
    required this.categories,
    required this.assets,
    required this.categoryFilterId,
    required this.search,
    required this.onCategoryFilterChanged,
    required this.onSearchChanged,
    this.mobileHeader,
  });

  final List<AssetCategory> categories;
  final List<Asset> assets;
  final int? categoryFilterId;
  final String search;
  final ValueChanged<int?> onCategoryFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final Widget? mobileHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final selectedId = ref.watch(selectedAssetIdProvider);
    final catMap = {for (final c in categories) c.id: c};

    final q = search.trim().toLowerCase();
    final filtered = assets.where((a) {
      if (categoryFilterId != null && a.categoryId != categoryFilterId) {
        return false;
      }
      if (q.isEmpty) return true;
      final catName = catMap[a.categoryId]?.name ?? '';
      return a.name.toLowerCase().contains(q) ||
          a.description.toLowerCase().contains(q) ||
          catName.toLowerCase().contains(q);
    }).toList();

    Asset? activeAsset;
    if (filtered.isNotEmpty) {
      activeAsset = filtered.cast<Asset?>().firstWhere(
            (a) => a?.id == selectedId,
            orElse: () => filtered.first,
          );
    }

    double totalPurchase = 0;
    double totalResale = 0;
    for (final a in filtered) {
      totalPurchase += a.purchasePrice;
      totalResale += a.resaleValue;
    }
    final retentionPct =
        totalPurchase > 0 ? (totalResale / totalPurchase) * 100 : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSplit = constraints.maxWidth >= 860;
        final hPad = isSplit ? 18.0 : 20.0;

        // Unified CustomScrollView so header, valuation, search, filter pills, and grid all scroll together!
        final galleryPane = CustomScrollView(
          slivers: [
            if (mobileHeader != null) SliverToBoxAdapter(child: mobileHeader!),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(hPad, 2, hPad, 12),
                child: AppleBentoCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  borderRadius: 16,
                  child: Wrap(
                    spacing: 24,
                    runSpacing: 10,
                    children: [
                      _ValuationBadge(
                        label: '总购买价',
                        value: '¥${totalPurchase.toStringAsFixed(0)}',
                      ),
                      _ValuationBadge(
                        label: '二手总估价',
                        value: '¥${totalResale.toStringAsFixed(0)}',
                        highlight: p.accentGold,
                      ),
                      _ValuationBadge(
                        label: '综合保值率',
                        value: '${retentionPct.toStringAsFixed(1)}%',
                        highlight:
                            retentionPct >= 65 ? p.toneAlly : p.toneCaution,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: TextField(
                  onChanged: onSearchChanged,
                  decoration: const InputDecoration(
                    hintText: '搜索资产名称、类型或说明',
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
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: AppleFilterPill(
                        label: '全部',
                        selected: categoryFilterId == null,
                        onTap: () => onCategoryFilterChanged(null),
                      ),
                    ),
                    ...categories.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: AppleFilterPill(
                          label: c.name,
                          selected: categoryFilterId == c.id,
                          onTap: () => onCategoryFilterChanged(
                            categoryFilterId == c.id ? null : c.id,
                          ),
                        ),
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
                  icon: LucideIcons.package,
                  title: '暂无资产记录',
                  subtitle: '自定义资产类型，记录购入价、二手估价与图片。',
                  actionLabel: '录入资产',
                  onAction: () => showAssetEditorDialog(
                    context,
                    ref,
                    categories: categories,
                  ),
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
                    maxCrossAxisExtent: isSplit ? 245 : 225,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final asset = filtered[index];
                      final catName =
                          catMap[asset.categoryId]?.name ?? '未分类';
                      final selected = asset.id == activeAsset?.id;
                      final ratio = asset.purchasePrice > 0
                          ? (asset.resaleValue / asset.purchasePrice * 100)
                          : 0.0;
                      final cardShape = ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(38),
                        side: BorderSide(
                          color: selected && isSplit
                              ? p.primaryAction
                              : p.border,
                          width: selected && isSplit ? 1.5 : 1,
                        ),
                      );
                      return AppleTapScale(
                        pressedScale: 0.97,
                        onTap: () {
                          ref
                              .read(selectedAssetIdProvider.notifier)
                              .select(asset.id);
                          if (!isSplit) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    _AssetDetailScaffold(assetId: asset.id),
                              ),
                            );
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          decoration: ShapeDecoration(
                            color: p.surface,
                            shape: cardShape,
                            shadows: p.cardShadow,
                          ),
                          child: ClipPath(
                            clipper: ShapeBorderClipper(shape: cardShape),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      StoredPhotoBox(
                                        photoData: asset.imageData,
                                        borderRadius: 0,
                                        fallbackIcon: LucideIcons.laptop,
                                        fallbackLabel: catName,
                                      ),
                                      Positioned(
                                        right: 10,
                                        top: 10,
                                        child: AppleLiquidGlass(
                                          variant: LiquidGlassVariant.clear,
                                          darkMediaScrim:
                                              asset.imageData != null,
                                          borderRadius: 999,
                                          useSquircle: false,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 9, vertical: 4),
                                          child: Text(
                                            '保值 ${ratio.toStringAsFixed(0)}%',
                                            style: context.monoStyle.copyWith(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: asset.imageData != null
                                                  ? Colors.white
                                                  : (ratio >= 65
                                                      ? p.toneAlly
                                                      : p.toneCaution),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(13, 11, 13, 13),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        asset.name,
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
                                          Expanded(
                                            child: Text(
                                              '估 ¥${asset.resaleValue.toStringAsFixed(0)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.monoStyle.copyWith(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: p.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              '原 ¥${asset.purchasePrice.toStringAsFixed(0)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: p.textMuted,
                                              ),
                                            ),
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
                    right: BorderSide(color: p.border, width: 1),
                  ),
                ),
                child: galleryPane,
              ),
            ),
            Expanded(
              flex: 6,
              child: activeAsset == null
                  ? ArchiveEmptyState(
                      icon: LucideIcons.package,
                      title: '选择一件资产',
                      subtitle: '查看购买价、二手估价、保值率与详细说明。',
                      actionLabel: '录入资产',
                      onAction: () => showAssetEditorDialog(
                        context,
                        ref,
                        categories: categories,
                      ),
                    )
                  : _AssetDetailPanel(
                      key: ValueKey(activeAsset.id),
                      asset: activeAsset,
                      categories: categories,
                      onDeleted: () => ref
                          .read(selectedAssetIdProvider.notifier)
                          .select(null),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ValuationBadge extends StatelessWidget {
  const _ValuationBadge({
    required this.label,
    required this.value,
    this.highlight,
  });

  final String label;
  final String value;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: context.monoStyle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: highlight ?? p.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AssetDetailScaffold extends ConsumerWidget {
  const _AssetDetailScaffold({required this.assetId});

  final int assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(assetsStreamProvider).value ?? const [];
    final categories =
        ref.watch(assetCategoriesStreamProvider).value ?? const [];
    final asset = assets.cast<Asset?>().firstWhere(
          (a) => a?.id == assetId,
          orElse: () => null,
        );
    if (asset == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('资产详情')),
        body: const Center(child: Text('该资产已删除')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(asset.name)),
      body: _AssetDetailPanel(
        asset: asset,
        categories: categories,
        onDeleted: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _AssetDetailPanel extends ConsumerWidget {
  const _AssetDetailPanel({
    super.key,
    required this.asset,
    required this.categories,
    required this.onDeleted,
  });

  final Asset asset;
  final List<AssetCategory> categories;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final dateFmt = DateFormat('yyyy年M月d日');
    final catName = categories
            .cast<AssetCategory?>()
            .firstWhere((c) => c?.id == asset.categoryId, orElse: () => null)
            ?.name ??
        '未分类';
    final diff = asset.resaleValue - asset.purchasePrice;
    final retention = asset.purchasePrice > 0
        ? (asset.resaleValue / asset.purchasePrice) * 100
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: AppleBentoCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: StoredPhotoBox(
                    photoData: asset.imageData,
                    borderRadius: 16,
                    fallbackIcon: LucideIcons.laptop,
                    fallbackLabel: '编辑即可上传实物图片',
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    ArchiveCodeTag(code: catName, accent: true),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () => showAssetEditorDialog(
                        context,
                        ref,
                        categories: categories,
                        existing: asset,
                      ),
                      child: const Text('编辑'),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: '删除资产',
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('删除这项资产？'),
                            content: Text('确定删除「${asset.name}」吗？'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: p.toneConflict,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('删除'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await ref
                              .read(databaseProvider)
                              .deleteAsset(asset.id);
                          onDeleted();
                        }
                      },
                      icon: Icon(LucideIcons.trash2,
                          size: 19, color: p.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  asset.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (asset.purchaseDate != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '购入于 ${dateFmt.format(asset.purchaseDate!)}',
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                ],
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Wrap(
                    spacing: 28,
                    runSpacing: 12,
                    children: [
                      _ValuationBadge(
                        label: '购买价',
                        value: '¥${asset.purchasePrice.toStringAsFixed(0)}',
                      ),
                      _ValuationBadge(
                        label: '二手估价',
                        value: '¥${asset.resaleValue.toStringAsFixed(0)}',
                        highlight: p.accentGold,
                      ),
                      _ValuationBadge(
                        label: '差额',
                        value:
                            '${diff >= 0 ? "+" : ""}¥${diff.toStringAsFixed(0)}',
                        highlight: diff >= 0 ? p.toneAlly : p.toneConflict,
                      ),
                      _ValuationBadge(
                        label: '保值率',
                        value: '${retention.toStringAsFixed(1)}%',
                        highlight:
                            retention >= 65 ? p.toneAlly : p.toneCaution,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const DossierSectionHeader(code: '', title: '详细说明'),
                const SizedBox(height: 10),
                SelectableText(
                  asset.description.isEmpty
                      ? '暂无详细说明，点击右上角「编辑」补充配置参数或成色信息。'
                      : asset.description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: asset.description.isEmpty
                            ? p.textMuted
                            : p.textPrimary,
                        height: 1.7,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
