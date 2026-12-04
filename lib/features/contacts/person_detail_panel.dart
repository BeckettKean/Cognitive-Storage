import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/photo_avatar.dart';
import 'contact_dialogs.dart';

class PersonDetailPanel extends ConsumerWidget {
  const PersonDetailPanel({
    super.key,
    required this.person,
    required this.allPeople,
    required this.onJumpToPerson,
    required this.onDeleted,
  });

  final PeopleData person;
  final List<PeopleData> allPeople;
  final ValueChanged<int> onJumpToPerson;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final events =
        ref.watch(personEventsStreamProvider(person.id)).value ?? const [];
    final relations =
        ref.watch(personRelationsStreamProvider(person.id)).value ?? const [];
    final tone = InterestTone.fromCode(person.interestWithMeType);
    final personById = {for (final item in allPeople) item.id: item};

    final roots = events.where((e) => e.parentEventId == null).toList();
    final childrenMap = <int, List<PersonEvent>>{};
    for (final e in events) {
      if (e.parentEventId != null) {
        childrenMap.putIfAbsent(e.parentEventId!, () => []).add(e);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Apple Contacts Hero Card
              AppleBentoCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        StoredPhotoAvatar(
                          name: person.name,
                          photoData: person.photoData,
                          size: 74,
                          borderColor: p.colorForTone(tone).withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Flexible(
                                    child: Text(
                                      person.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium,
                                    ),
                                  ),
                                  if (person.alias.isNotEmpty) ...[
                                    const SizedBox(width: 10),
                                    Text(
                                      person.alias,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 8),
                              InterestTonePill(tone: tone),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => showPersonEditorDialog(
                            context,
                            ref,
                            existing: person,
                          ),
                          child: const Text('编辑'),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: '删除人脉',
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('删除人脉档案？'),
                                content: Text(
                                  '删除「${person.name}」会同步移除关联的事件与关系连线。',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('取消'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: p.toneConflict,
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
                                  .deletePerson(person.id);
                              onDeleted();
                            }
                          },
                          icon: Icon(LucideIcons.trash2,
                              size: 20, color: p.textMuted),
                        ),
                      ],
                    ),
                    if (person.notes.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        person.notes,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 20),
                    LayoutBuilder(
                      builder: (context, c) {
                        final wide = c.maxWidth >= 560;
                        final a = _ObservationTile(
                          title: '外貌与体态',
                          icon: LucideIcons.eye,
                          value: person.appearanceDesc,
                          placeholder: '尚未记录',
                        );
                        final b = _ObservationTile(
                          title: '常穿衣服',
                          icon: LucideIcons.shirt,
                          value: person.frequentClothing,
                          placeholder: '尚未记录',
                        );
                        if (wide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: a),
                              const SizedBox(width: 12),
                              Expanded(child: b),
                            ],
                          );
                        }
                        return Column(
                          children: [a, const SizedBox(height: 10), b],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _ObservationTile(
                      title: '与我利益关系',
                      icon: LucideIcons.scale,
                      value: person.interestWithMe,
                      placeholder: '尚未梳理',
                      tint: p.colorForTone(tone),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Events & Sub-Events
              DossierSectionHeader(
                code: '',
                title: '事件与子事件 (${events.length})',
                trailing: TextButton.icon(
                  onPressed: () => showEventEditorDialog(
                    context,
                    ref,
                    personId: person.id,
                  ),
                  icon: const Icon(LucideIcons.plus, size: 17),
                  label: const Text('添加事件'),
                ),
              ),
              const SizedBox(height: 12),
              if (roots.isEmpty)
                AppleBentoCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    '暂无记录事件。点击右上角「添加事件」，并可在事件下继续挂载「子事件」。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...roots.map(
                  (root) => _EventTreeCard(
                    event: root,
                    subEvents: childrenMap[root.id] ?? const [],
                    onAddSubEvent: () => showEventEditorDialog(
                      context,
                      ref,
                      personId: person.id,
                      parentEventId: root.id,
                      parentEventTitle: root.title,
                    ),
                    onEditEvent: (ev) => showEventEditorDialog(
                      context,
                      ref,
                      personId: person.id,
                      parentEventId: ev.parentEventId,
                      parentEventTitle:
                          ev.parentEventId != null ? root.title : null,
                      existing: ev,
                    ),
                    onDeleteEvent: (ev) =>
                        ref.read(databaseProvider).deletePersonEvent(ev.id),
                  ),
                ),

              const SizedBox(height: 28),

              // Relations with Other People
              DossierSectionHeader(
                code: '',
                title: '与他人利益关系 (${relations.length})',
                trailing: TextButton.icon(
                  onPressed: allPeople.length < 2
                      ? null
                      : () => showRelationEditorDialog(
                            context,
                            ref,
                            allPeople: allPeople,
                            initialSourcePersonId: person.id,
                          ),
                  icon: const Icon(LucideIcons.link, size: 17),
                  label: const Text('建立关系'),
                ),
              ),
              const SizedBox(height: 12),
              if (relations.isEmpty)
                AppleBentoCard(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    allPeople.length < 2
                        ? '添加至少两位人脉后即可建立彼此利益关系。'
                        : '暂未建立此人与他人的利益关系。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                AppleBentoCard(
                  padding: EdgeInsets.zero,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: relations.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: 68,
                      color: p.border,
                    ),
                    itemBuilder: (context, index) {
                      final rel = relations[index];
                      final isSource = rel.sourcePersonId == person.id;
                      final otherId =
                          isSource ? rel.targetPersonId : rel.sourcePersonId;
                      final other = personById[otherId];
                      final relTone = InterestTone.fromCode(rel.relationTone);
                      final relColor = p.colorForTone(relTone);
                      final arrow = rel.isBidirectional
                          ? '↔'
                          : (isSource ? '→' : '←');

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 8),
                        onTap: other != null
                            ? () => onJumpToPerson(other.id)
                            : null,
                        leading: StoredPhotoAvatar(
                          name: other?.name ?? '?',
                          photoData: other?.photoData,
                          size: 40,
                          borderColor: relColor.withValues(alpha: 0.6),
                        ),
                        title: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${person.name} $arrow ${other?.name ?? "已删除"}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                              ),
                            ),
                            InterestTonePill(
                              tone: relTone,
                              compact: true,
                              customLabel: rel.relationLabel,
                            ),
                          ],
                        ),
                        subtitle: rel.interestDescription.isNotEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  rel.interestDescription,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              )
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => showRelationEditorDialog(
                                context,
                                ref,
                                allPeople: allPeople,
                                existing: rel,
                              ),
                              icon: Icon(LucideIcons.pencil,
                                  size: 17, color: p.textSecondary),
                            ),
                            IconButton(
                              onPressed: () => ref
                                  .read(databaseProvider)
                                  .deletePersonRelation(rel.id),
                              icon: Icon(LucideIcons.unlink,
                                  size: 17, color: p.textMuted),
                            ),
                          ],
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

class _ObservationTile extends StatelessWidget {
  const _ObservationTile({
    required this.title,
    required this.icon,
    required this.value,
    required this.placeholder,
    this.tint,
  });

  final String title;
  final IconData icon;
  final String value;
  final String placeholder;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: tint ?? p.textSecondary),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tint ?? p.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value.isEmpty ? placeholder : value,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: value.isEmpty ? p.textMuted : p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventTreeCard extends StatelessWidget {
  const _EventTreeCard({
    required this.event,
    required this.subEvents,
    required this.onAddSubEvent,
    required this.onEditEvent,
    required this.onDeleteEvent,
  });

  final PersonEvent event;
  final List<PersonEvent> subEvents;
  final VoidCallback onAddSubEvent;
  final ValueChanged<PersonEvent> onEditEvent;
  final ValueChanged<PersonEvent> onDeleteEvent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dateFmt = DateFormat('yyyy.MM.dd');
    final impColor = switch (event.importance) {
      3 => p.toneCaution,
      2 => p.accentGold,
      _ => p.textMuted,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppleBentoCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: impColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            event.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (event.eventDate != null)
                            Text(
                              dateFmt.format(event.eventDate!),
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                        ],
                      ),
                      if (event.description.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          event.description,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onAddSubEvent,
                  child: const Text('+ 子事件', style: TextStyle(fontSize: 12.5)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onEditEvent(event),
                  icon: Icon(LucideIcons.pencil,
                      size: 16, color: p.textSecondary),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onDeleteEvent(event),
                  icon: Icon(LucideIcons.trash2,
                      size: 16, color: p.textMuted),
                ),
              ],
            ),
            if (subEvents.isNotEmpty) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Column(
                  children: subEvents.map((sub) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            LucideIcons.cornerDownRight,
                            size: 16,
                            color: p.accentGold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        sub.title,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (sub.eventDate != null)
                                      Text(
                                        dateFmt.format(sub.eventDate!),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: p.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                                if (sub.description.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    sub.description,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => onEditEvent(sub),
                            icon: Icon(LucideIcons.pencil,
                                size: 15, color: p.textSecondary),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => onDeleteEvent(sub),
                            icon: Icon(LucideIcons.trash2,
                                size: 15, color: p.textMuted),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
