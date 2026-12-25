import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';

/// Clean, structured hierarchical directory view — serves both as the Outline mode
/// AND as the primary clutter-free Family Directory when Visual Tree is disabled in Settings.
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
    final settings = controller.settings;
    final scale = settings.displayDensity.scaleFactor;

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
    final monoColor = controller.activeAccentColor(isDark);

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
          monochromeColor: monoColor,
        );
        final hasChildren = item.meta.directChildrenCount > 0;
        final isCollapsed = controller.collapsedNodeIds.contains(item.member.id);
        final isSelected = controller.selectedMemberId == item.member.id;
        final indent = (item.depth * 16.0).clamp(0.0, 96.0);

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
                      Container(width: 3.5, color: color),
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
                          padding: EdgeInsets.symmetric(
                            vertical: (12 * scale).clamp(8.0, 16.0),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (settings.showLineageCodes) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.10),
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
                                  ],
                                  Expanded(
                                    child: Text(
                                      item.member.displayNameWithTitle,
                                      style: AppTypography.body.copyWith(
                                        fontSize: (14 * scale).clamp(12.5, 17.0),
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
                                  if (settings.showMotherAndSpouseInfo &&
                                      (item.meta.parentHasMultipleSpouses ||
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
                                  if (settings.showMotherAndSpouseInfo &&
                                      item.member.spouses.isNotEmpty)
                                    Text(
                                      '· ${item.member.gender == Gender.female ? 'الزوج' : 'الزوجة'}: ${item.member.spouses.map((s) => s.name).join('، ')}',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.rose,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  if (settings.showLifespanYears &&
                                      item.member.lifespanText.isNotEmpty)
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
