import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

/// Scalable hierarchical directory view ideal for massive trees with hundreds of members.
class OutlineTreeView extends StatelessWidget {
  const OutlineTreeView({
    super.key,
    required this.controller,
    required this.onOpenMemberDetails,
    required this.onQuickAddChild,
  });

  final FamilyTreeController controller;
  final ValueChanged<String> onOpenMemberDetails;
  final ValueChanged<String> onQuickAddChild;

  @override
  Widget build(BuildContext context) {
    final rootId = controller.document.rootId;
    final flatItems = <_OutlineEntry>[];
    final visited = <String>{};
    final focusedIds = controller.focusedBranchMemberIds;

    void walk(String id, int depth) {
      if (!visited.add(id)) return;
      final m = controller.intel.memberById[id];
      final meta = controller.intel.metaById[id];
      if (m == null || meta == null) return;

      if (focusedIds.isEmpty || focusedIds.contains(id)) {
        flatItems.add(_OutlineEntry(member: m, meta: meta, depth: depth));
      }

      if (controller.collapsedNodeIds.contains(id)) return;
      for (final kid in controller.intel.childrenByParentId[id] ?? const <FamilyMember>[]) {
        walk(kid.id, depth + 1);
      }
    }

    walk(rootId, 0);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 96),
      itemCount: flatItems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final item = flatItems[index];
        final color = controller.intel.resolveNodeColor(
          item.member.id,
          controller.colorMode,
          isDark: isDark,
        );
        final hasChildren = item.meta.directChildrenCount > 0;
        final isCollapsed = controller.collapsedNodeIds.contains(item.member.id);
        final isSelected = controller.selectedMemberId == item.member.id;
        final indent = (item.depth * 18.0).clamp(0.0, 126.0);

        return Padding(
          padding: EdgeInsetsDirectional.only(start: indent),
          child: Material(
            color: isDark ? const Color(0xFF1A282D) : Colors.white,
            borderRadius: BorderRadius.circular(13),
            elevation: isSelected ? 3 : 0.8,
            child: InkWell(
              onTap: () {
                controller.selectMember(item.member.id);
                onOpenMemberDetails(item.member.id);
              },
              borderRadius: BorderRadius.circular(13),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: isSelected
                        ? color
                        : color.withValues(alpha: isDark ? 0.35 : 0.22),
                    width: isSelected ? 1.8 : 1.0,
                  ),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      // Colored branch stripe rail
                      Container(
                        width: 6,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: const BorderRadiusDirectional.only(
                            topStart: Radius.circular(12),
                            bottomStart: Radius.circular(12),
                          ),
                        ),
                      ),
                      if (hasChildren)
                        IconButton(
                          onPressed: () =>
                              controller.toggleCollapse(item.member.id),
                          icon: Icon(
                            isCollapsed
                                ? Icons.chevron_left_rounded
                                : Icons.expand_more_rounded,
                            color: color,
                          ),
                          visualDensity: VisualDensity.compact,
                        )
                      else
                        const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.meta.lineageCode,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      item.member.displayNameWithTitle,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    'الجيل ${item.meta.generation} • ${item.meta.activeBranchName}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? Colors.white60
                                          : Colors.black54,
                                    ),
                                  ),
                                  if ((item.meta.parentHasMultipleSpouses ||
                                          item.meta.isMaternalHalfBranch) &&
                                      item.meta.motherName != null)
                                    Text(
                                      '• ${item.meta.secondParentPrefix}: ${item.meta.motherName}${item.meta.isMaternalHalfBranch ? ' (أخ لأم)' : ''}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: item.meta.motherBadgeColor ??
                                            Colors.pink.shade400,
                                      ),
                                    ),
                                  if (item.member.lifespanText.isNotEmpty)
                                    Text(
                                      item.member.lifespanText,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: item.member.isDeceased
                                            ? const Color(0xFFB45309)
                                            : (isDark
                                                ? Colors.white60
                                                : Colors.black54),
                                      ),
                                    ),
                                  if (isCollapsed &&
                                      item.meta.totalDescendantsCount > 0)
                                    Text(
                                      '(+${item.meta.totalDescendantsCount} ذرية مطوية)',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: color,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'إضافة ابن / ابنة',
                        onPressed: () => onQuickAddChild(item.member.id),
                        icon: Icon(Icons.person_add_alt_1_rounded, color: color, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OutlineEntry {
  const _OutlineEntry({
    required this.member,
    required this.meta,
    required this.depth,
  });

  final FamilyMember member;
  final MemberComputedMeta meta;
  final int depth;
}
