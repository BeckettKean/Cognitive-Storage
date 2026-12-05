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
import 'profile_dialogs.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _sectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final profile = ref.watch(userProfileStreamProvider).value;
    final features = ref.watch(profileFeaturesStreamProvider).value ?? const [];
    final stages = ref.watch(lifeStagesStreamProvider).value ?? const [];
    final memories = ref.watch(memoriesStreamProvider).value ?? const [];
    final stageMap = {for (final s in stages) s.id: s};
    final isDesktop = MediaQuery.sizeOf(context).width >= 860;
    final topInset = isDesktop ? 0.0 : MediaQuery.paddingOf(context).top;

    final String actionTooltip = switch (_sectionIndex) {
      0 => '新增 Feature',
      1 => '新增人生阶段',
      _ => '写回忆',
    };

    void handleAddAction() {
      if (_sectionIndex == 0) {
        showFeatureEditorDialog(context, ref);
      } else if (_sectionIndex == 1) {
        showStageEditorDialog(context, ref);
      } else {
        showMemoryEditorDialog(context, ref, stages: stages);
      }
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 28 : 20,
        isDesktop ? 24 : topInset + 10,
        isDesktop ? 28 : 20,
        isDesktop ? 52 : 114,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isDesktop) ...[
                Text('我', style: Theme.of(context).textTheme.displaySmall),
                const SizedBox(height: 18),
              ],

              // Apple ID Style Identity Hero Card
              AppleBentoCard(
                padding: EdgeInsets.all(isDesktop ? 24 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        StoredPhotoAvatar(
                          name: profile?.name ?? '我',
                          photoData: profile?.avatarData,
                          size: isDesktop ? 74 : 62,
                          borderColor: p.accentGold.withValues(alpha: 0.4),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile?.name ?? '档案主',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  ArchiveCodeTag(
                                    code: profile?.age != null
                                        ? '${profile!.age} 岁'
                                        : '年龄未设',
                                  ),
                                  ArchiveCodeTag(
                                    code: profile?.gender ?? '未设定',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => showEditProfileDialog(
                            context,
                            ref,
                            existing: profile,
                          ),
                          child: const Text('编辑'),
                        ),
                      ],
                    ),
                    if ((profile?.bio ?? '').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        profile!.bio,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: p.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 13),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Wrap(
                        spacing: 24,
                        runSpacing: 8,
                        children: [
                          _MetricSummary(
                              label: '个人 Feature', count: features.length),
                          _MetricSummary(label: '人生阶段', count: stages.length),
                          _MetricSummary(
                              label: 'Memory 回忆', count: memories.length),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 4-control row: Feature | 阶段时间线 | Memory + Pen Icon Button (all 100% visible)
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: ArchiveSegmentedTabs<int>(
                          compact: !isDesktop,
                          items: const [
                            ArchiveTabItem(value: 0, label: 'Feature'),
                            ArchiveTabItem(value: 1, label: '阶段时间线'),
                            ArchiveTabItem(value: 2, label: 'Memory'),
                          ],
                          selected: _sectionIndex,
                          onChanged: (v) => setState(() => _sectionIndex = v),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: actionTooltip,
                    child: AppleTapScale(
                      semanticsLabel: actionTooltip,
                      pressedScale: 0.92,
                      onTap: handleAddAction,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: ShapeDecoration(
                              color: p.primaryAction,
                              shape: ContinuousRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: Icon(
                              LucideIcons.penLine,
                              size: 17,
                              color: p.onPrimaryAction,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              if (_sectionIndex == 0)
                _FeaturesGrid(
                  features: features,
                  onAdd: () => showFeatureEditorDialog(context, ref),
                  onEdit: (f) =>
                      showFeatureEditorDialog(context, ref, existing: f),
                  onDelete: (f) =>
                      ref.read(databaseProvider).deleteFeature(f.id),
                )
              else if (_sectionIndex == 1)
                _LifeStagesTimeline(
                  stages: stages,
                  memories: memories,
                  onAdd: () => showStageEditorDialog(context, ref),
                  onEdit: (s) =>
                      showStageEditorDialog(context, ref, existing: s),
                  onDelete: (s) =>
                      ref.read(databaseProvider).deleteLifeStage(s.id),
                )
              else
                _MemoriesSection(
                  memories: memories,
                  stageMap: stageMap,
                  onAdd: () =>
                      showMemoryEditorDialog(context, ref, stages: stages),
                  onRead: (m) => showMemoryReaderDialog(
                    context,
                    memory: m,
                    stageTitle:
                        m.stageId != null ? stageMap[m.stageId]?.title : null,
                    onEdit: () => showMemoryEditorDialog(
                      context,
                      ref,
                      stages: stages,
                      existing: m,
                    ),
                  ),
                  onEdit: (m) => showMemoryEditorDialog(
                    context,
                    ref,
                    stages: stages,
                    existing: m,
                  ),
                  onDelete: (m) =>
                      ref.read(databaseProvider).deleteMemory(m.id),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricSummary extends StatelessWidget {
  const _MetricSummary({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '$count',
          style: context.monoStyle.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12.5, color: p.textSecondary)),
      ],
    );
  }
}

class _FeaturesGrid extends StatelessWidget {
  const _FeaturesGrid({
    required this.features,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<ProfileFeature> features;
  final VoidCallback onAdd;
  final ValueChanged<ProfileFeature> onEdit;
  final ValueChanged<ProfileFeature> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (features.isEmpty) {
      return ArchiveEmptyState(
        icon: LucideIcons.brain,
        title: '暂无个人 Feature',
        subtitle: '将自己的性格倾向、决策习惯与偏好记录于此。',
        actionLabel: '新增 Feature',
        onAction: onAdd,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 660 ? 2 : 1;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: features.map((f) {
            final cardWidth = cols == 2
                ? (constraints.maxWidth - 14) / 2
                : constraints.maxWidth;
            return SizedBox(
              width: cardWidth,
              child: AppleBentoCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ArchiveCodeTag(code: f.category, accent: true),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => onEdit(f),
                          icon: Icon(LucideIcons.pencil,
                              size: 16, color: p.textSecondary),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => onDelete(f),
                          icon: Icon(LucideIcons.trash2,
                              size: 16, color: p.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      f.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (f.detail.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        f.detail,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _LifeStagesTimeline extends StatelessWidget {
  const _LifeStagesTimeline({
    required this.stages,
    required this.memories,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<LifeStage> stages;
  final List<Memory> memories;
  final VoidCallback onAdd;
  final ValueChanged<LifeStage> onEdit;
  final ValueChanged<LifeStage> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fmt = DateFormat('yyyy.MM');

    if (stages.isEmpty) {
      return ArchiveEmptyState(
        icon: LucideIcons.gitBranch,
        title: '人生阶段时间线为空',
        subtitle: '按时间划分你的人生章节，观察每一阶段的主题与成长。',
        actionLabel: '新增阶段',
        onAction: onAdd,
      );
    }

    return Column(
      children: List.generate(stages.length, (index) {
        final stage = stages[index];
        final isLast = index == stages.length - 1;
        final isCurrent = stage.endDate == null;
        final linkedCount =
            memories.where((m) => m.stageId == stage.id).length;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 32,
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 22),
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCurrent ? p.accentGold : p.surface,
                        border: Border.all(
                          color: isCurrent ? p.accentGold : p.textMuted,
                          width: 2,
                        ),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(width: 1.5, color: p.borderStrong),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: AppleBentoCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ArchiveCodeTag(
                              code:
                                  '${fmt.format(stage.startDate)} – ${stage.endDate != null ? fmt.format(stage.endDate!) : "至今"}',
                              accent: isCurrent,
                            ),
                            if (linkedCount > 0) ...[
                              const SizedBox(width: 8),
                              ArchiveCodeTag(code: '$linkedCount 篇回忆'),
                            ],
                            const Spacer(),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => onEdit(stage),
                              icon: Icon(LucideIcons.pencil,
                                  size: 16, color: p.textSecondary),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => onDelete(stage),
                              icon: Icon(LucideIcons.trash2,
                                  size: 16, color: p.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          stage.title,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (stage.summary.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            stage.summary,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: p.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _MemoriesSection extends StatelessWidget {
  const _MemoriesSection({
    required this.memories,
    required this.stageMap,
    required this.onAdd,
    required this.onRead,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Memory> memories;
  final Map<int, LifeStage> stageMap;
  final VoidCallback onAdd;
  final ValueChanged<Memory> onRead;
  final ValueChanged<Memory> onEdit;
  final ValueChanged<Memory> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dateFmt = DateFormat('yyyy年M月d日');

    if (memories.isEmpty) {
      return ArchiveEmptyState(
        icon: LucideIcons.bookOpen,
        title: '尚未写下回忆文章',
        subtitle: '将值得珍藏的场景与感悟记录成小文章，留给未来的自己。',
        actionLabel: '写第一篇回忆',
        onAction: onAdd,
      );
    }

    return Column(
      children: memories.map((m) {
        final stage = m.stageId != null ? stageMap[m.stageId] : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: AppleTapScale(
            pressedScale: 0.98,
            onTap: () => onRead(m),
            child: AppleBentoCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        dateFmt.format(m.memoryDate),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.accentGold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ArchiveCodeTag(code: m.moodTag),
                      if (stage != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            stage.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onEdit(m),
                        icon: Icon(LucideIcons.pencil,
                            size: 16, color: p.textSecondary),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onDelete(m),
                        icon: Icon(LucideIcons.trash2,
                            size: 16, color: p.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    m.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (m.content.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      m.content,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: p.textSecondary,
                            height: 1.65,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
