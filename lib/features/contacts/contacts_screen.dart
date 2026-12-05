import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_avatar.dart';
import 'contact_dialogs.dart';
import 'deduction_graph_view.dart';
import 'person_detail_panel.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  bool _graphMode = false;
  String _search = '';
  InterestTone? _toneFilter;

  Future<void> _addPerson(bool openMobileDetail) async {
    final newId = await showPersonEditorDialog(context, ref);
    if (newId != null) {
      ref.read(selectedPersonIdProvider.notifier).select(newId);
      if (openMobileDetail && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _PersonDetailScaffold(personId: newId),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final peopleAsync = ref.watch(peopleStreamProvider);
    final relations = ref.watch(allRelationsStreamProvider).value ?? const [];
    final selectedId = ref.watch(selectedPersonIdProvider);
    final p = context.palette;

    return peopleAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('加载人脉失败：$err')),
      data: (allPeople) {
        final q = _search.trim().toLowerCase();
        final filtered = allPeople.where((person) {
          if (_toneFilter != null &&
              person.interestWithMeType != _toneFilter!.code) {
            return false;
          }
          if (q.isEmpty) return true;
          return person.name.toLowerCase().contains(q) ||
              person.alias.toLowerCase().contains(q) ||
              person.appearanceDesc.toLowerCase().contains(q) ||
              person.frequentClothing.toLowerCase().contains(q) ||
              person.interestWithMe.toLowerCase().contains(q);
        }).toList();

        PeopleData? activePerson;
        if (filtered.isNotEmpty) {
          activePerson = filtered.cast<PeopleData?>().firstWhere(
                (item) => item?.id == selectedId,
                orElse: () => filtered.first,
              );
        }

        final isDesktop = MediaQuery.sizeOf(context).width >= 860;
        final topInset = isDesktop ? 0.0 : MediaQuery.paddingOf(context).top;
        final headerBar = Padding(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 24 : 20,
            isDesktop ? 22 : topInset + 10,
            isDesktop ? 24 : 20,
            14,
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isDesktop) ...[
                    Text('人脉', style: Theme.of(context).textTheme.displaySmall),
                    const SizedBox(width: 18),
                  ],
                  ArchiveSegmentedTabs<bool>(
                    compact: !isDesktop,
                    items: const [
                      ArchiveTabItem(value: false, label: '档案'),
                      ArchiveTabItem(value: true, label: '关系图谱'),
                    ],
                    selected: _graphMode,
                    onChanged: (v) => setState(() => _graphMode = v),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (allPeople.length >= 2)
                    OutlinedButton.icon(
                      onPressed: () => showRelationEditorDialog(
                        context,
                        ref,
                        allPeople: allPeople,
                        initialSourcePersonId: activePerson?.id,
                      ),
                      icon: const Icon(LucideIcons.link, size: 15),
                      label: const Text('建立关系'),
                    ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _addPerson(!isDesktop),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('新增人脉'),
                  ),
                ],
              ),
            ],
          ),
        );

        if (!_graphMode && !isDesktop) {
          return _PeopleListPane(
            people: filtered,
            selectedId: activePerson?.id,
            toneFilter: _toneFilter,
            mobileHeader: headerBar,
            onToneChanged: (t) => setState(() => _toneFilter = t),
            onSearchChanged: (s) => setState(() => _search = s),
            onAddPerson: () => _addPerson(true),
            onSelectPerson: (person) {
              ref.read(selectedPersonIdProvider.notifier).select(person.id);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => _PersonDetailScaffold(personId: person.id),
                ),
              );
            },
          );
        }

        return Column(
          children: [
            headerBar,
            Expanded(
              child: _graphMode
                  ? (allPeople.isEmpty
                      ? ArchiveEmptyState(
                          icon: LucideIcons.network,
                          title: '关系图谱为空',
                          subtitle: '添加人脉并建立彼此关联后，系统将自动呈现可交互关系画布。',
                          actionLabel: '新增人脉',
                          onAction: () => _addPerson(false),
                        )
                      : DeductionGraphView(
                          people: allPeople,
                          relations: relations,
                          onInspectPerson: (id) {
                            ref
                                .read(selectedPersonIdProvider.notifier)
                                .select(id);
                            setState(() => _graphMode = false);
                          },
                        ))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isSplit = constraints.maxWidth >= 820;

                        final listPane = _PeopleListPane(
                          people: filtered,
                          selectedId: activePerson?.id,
                          toneFilter: _toneFilter,
                          onToneChanged: (t) => setState(() => _toneFilter = t),
                          onSearchChanged: (s) => setState(() => _search = s),
                          onAddPerson: () => _addPerson(!isSplit),
                          onSelectPerson: (person) {
                            ref
                                .read(selectedPersonIdProvider.notifier)
                                .select(person.id);
                            if (!isSplit) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      _PersonDetailScaffold(personId: person.id),
                                ),
                              );
                            }
                          },
                        );

                        if (!isSplit) return listPane;

                        return Row(
                          children: [
                            SizedBox(
                              width: 332,
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border(
                                    right:
                                        BorderSide(color: p.border, width: 0.7),
                                  ),
                                ),
                                child: listPane,
                              ),
                            ),
                            Expanded(
                              child: activePerson == null
                                  ? ArchiveEmptyState(
                                      icon: LucideIcons.users,
                                      title: '暂无人脉档案',
                                      subtitle:
                                          '记录你见过的关键人物、外貌体态、衣着风格、事件脉络与利益关系。',
                                      actionLabel: '新增人脉',
                                      onAction: () => _addPerson(false),
                                    )
                                  : PersonDetailPanel(
                                      key: ValueKey(activePerson.id),
                                      person: activePerson,
                                      allPeople: allPeople,
                                      onJumpToPerson: (targetId) {
                                        ref
                                            .read(selectedPersonIdProvider
                                                .notifier)
                                            .select(targetId);
                                      },
                                      onDeleted: () {
                                        ref
                                            .read(selectedPersonIdProvider
                                                .notifier)
                                            .select(null);
                                      },
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PeopleListPane extends StatelessWidget {
  const _PeopleListPane({
    required this.people,
    required this.selectedId,
    required this.toneFilter,
    required this.onToneChanged,
    required this.onSearchChanged,
    required this.onAddPerson,
    required this.onSelectPerson,
    this.mobileHeader,
  });

  final List<PeopleData> people;
  final int? selectedId;
  final InterestTone? toneFilter;
  final ValueChanged<InterestTone?> onToneChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onAddPerson;
  final ValueChanged<PeopleData> onSelectPerson;
  final Widget? mobileHeader;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDesktop = MediaQuery.sizeOf(context).width >= 860;
    final hPad = isDesktop ? 16.0 : 20.0;

    return CustomScrollView(
      slivers: [
        if (mobileHeader != null) SliverToBoxAdapter(child: mobileHeader!),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 10),
            child: TextField(
              onChanged: onSearchChanged,
              decoration: const InputDecoration(
                hintText: '搜索姓名、外貌或利益关系',
                prefixIcon: Icon(LucideIcons.search, size: 17),
                isDense: true,
              ),
            ),
          ),
        ),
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
                    selected: toneFilter == null,
                    onTap: () => onToneChanged(null),
                  ),
                ),
                ...InterestTone.values.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: AppleFilterPill(
                      label: t.label.split(' · ').first,
                      selected: toneFilter == t,
                      onTap: () => onToneChanged(toneFilter == t ? null : t),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        if (people.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: ArchiveEmptyState(
              icon: LucideIcons.users,
              title: '暂无匹配人脉',
              subtitle: '点击右上角「新增人脉」建立档案。',
              actionLabel: '新增人脉',
              onAction: onAddPerson,
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              2,
              hPad,
              isDesktop ? 24 : 110,
            ),
            sliver: SliverList.separated(
              itemCount: people.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final person = people[index];
                final selected = person.id == selectedId;
                final tone = InterestTone.fromCode(person.interestWithMeType);
                return AppleTapScale(
                  pressedScale: 0.98,
                  onTap: () => onSelectPerson(person),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.all(14),
                    decoration: ShapeDecoration(
                      color: selected
                          ? p.surface
                          : p.surfaceElevated.withValues(alpha: 0.65),
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(32),
                        side: BorderSide(
                          color: selected ? p.primaryAction : p.border,
                          width: selected ? 1.3 : 1,
                        ),
                      ),
                      shadows: selected ? p.cardShadow : null,
                    ),
                    child: Row(
                      children: [
                        StoredPhotoAvatar(
                          name: person.name,
                          photoData: person.photoData,
                          size: 44,
                          borderColor:
                              p.colorForTone(tone).withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      person.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                  InterestTonePill(
                                    tone: tone,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                person.interestWithMe.isNotEmpty
                                    ? person.interestWithMe
                                    : (person.frequentClothing.isNotEmpty
                                        ? person.frequentClothing
                                        : '暂无补充说明'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textSecondary,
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
  }
}

class _PersonDetailScaffold extends ConsumerWidget {
  const _PersonDetailScaffold({required this.personId});

  final int personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allPeople = ref.watch(peopleStreamProvider).value ?? const [];
    final person = allPeople.cast<PeopleData?>().firstWhere(
          (p) => p?.id == personId,
          orElse: () => null,
        );
    if (person == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('人物档案')),
        body: const Center(child: Text('该档案已删除')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(person.name)),
      body: PersonDetailPanel(
        person: person,
        allPeople: allPeople,
        onJumpToPerson: (targetId) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => _PersonDetailScaffold(personId: targetId),
            ),
          );
        },
        onDeleted: () => Navigator.of(context).pop(),
      ),
    );
  }
}
