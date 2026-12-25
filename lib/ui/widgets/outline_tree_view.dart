import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';

/// Scalable hierarchical directory view adhering to the strict 8pt design system.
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
      for (final kid
          in controller.intel.childrenByParentId[id] ?? const <FamilyMember>[]) {
        walk(kid.id, depth + 1);
      }
    }

    walk(rootId, 0);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.separated(
      padding: AppSpacing.pageWithFab,
      itemCount: flatItems.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
        final indent = (item.depth * 16.0).clamp(0.0, 112.0);

        return Padding(
          padding: EdgeInsetsDirectional.only(start: indent),
          child: Material(
            color: AppColors.surface(isDark),
            borderRadius: AppRadius.mdAll,
            child: InkWell(
              onTap: () {
                controller.selectMember(item.member.id);
                onOpenMemberDetails(item.member.id);
              },
              borderRadius: AppRadius.mdAll,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: isSelected ? color : AppColors.border(isDark),
                    width: isSelected
                        ? AppSizes.strokeActive
                        : AppSizes.strokeHairline,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Container(width: 4, color: color),
                      if (hasChildren)
                        IconButton(
                          onPressed: () =>
                              controller.toggleCollapse(item.member.id),
                          icon: Icon(
                            isCollapsed
                                ? Icons.chevron_left_rounded
                                : Icons.expand_more_rounded,
                            color: color,
                            size: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        )
                      else
                        const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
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
                                      color: color.withValues(alpha: 0.12),
                                      borderRadius: AppRadius.smAll,
                                    ),
                                    child: Text(
                                      item.meta.lineageCode,
                                      style: AppTypography.micro.copyWith(
                                        color: color,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      item.member.displayNameWithTitle,
                                      style: AppTypography.body.copyWith(
                                        color: AppColors.ink(isDark),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  Text(
                                    'الجيل ${item.meta.generation} · ${item.meta.activeBranchName}',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.inkMuted(isDark),
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  if ((item.meta.parentHasMultipleSpouses ||
                                          item.meta.isMaternalHalfBranch ||
                                          item.meta.motherLinkedFamilyName !=
                                              null) &&
                                      item.meta.motherName != null)
                                    Text(
                                      '· ${item.meta.secondParentPrefix}: ${item.meta.motherName}${item.meta.isMaternalHalfBranch ? ' (أخ لأم)' : ''}',
                                      style: AppTypography.caption.copyWith(
                                        color: item.meta.motherBadgeColor ??
                                            AppColors.rose,
                                      ),
                                    ),
                                  if (item.member.lifespanText.isNotEmpty)
                                    Text(
                                      item.member.lifespanText,
                                      style: AppTypography.caption.copyWith(
                                        color: item.member.isDeceased
                                            ? AppColors.brass
                                            : AppColors.inkMuted(isDark),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  if (isCollapsed &&
                                      item.meta.totalDescendantsCount > 0)
                                    Text(
                                      '(+${item.meta.totalDescendantsCount} ذرية مطوية)',
                                      style: AppTypography.caption.copyWith(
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
                        icon: Icon(
                          Icons.person_add_alt_1_outlined,
                          color: AppColors.inkMuted(isDark),
                          size: 20,
                        ),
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
