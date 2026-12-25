import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../theme/app_theme.dart';

/// Structured, high-readability architectural family member card following the strict 8pt grid.
class MemberNodeCard extends StatelessWidget {
  const MemberNodeCard({
    super.key,
    required this.member,
    required this.meta,
    required this.accentColor,
    required this.isSelected,
    required this.isHighlighted,
    required this.isDimmed,
    required this.isCollapsed,
    required this.isHorizontal,
    required this.onTap,
    required this.onQuickAddChild,
    required this.onToggleCollapse,
  });

  final FamilyMember member;
  final MemberComputedMeta meta;
  final Color accentColor;
  final bool isSelected;
  final bool isHighlighted;
  final bool isDimmed;
  final bool isCollapsed;
  final bool isHorizontal;
  final VoidCallback onTap;
  final VoidCallback onQuickAddChild;
  final VoidCallback onToggleCollapse;

  String get _initial {
    final trimmed = member.name.trim();
    if (trimmed.isEmpty) return '؟';
    return trimmed.characters.first;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = AppColors.surface(isDark);
    final textColor = AppColors.ink(isDark);
    final mutedColor = AppColors.inkMuted(isDark);

    final isRoot = meta.generation == 1;
    final hasChildren = meta.directChildrenCount > 0;
    final hasLinkedSpouse = member.spouses.any((s) => s.isLinkedToMember);

    final borderColor = isSelected
        ? accentColor
        : isHighlighted
            ? AppColors.brass
            : AppColors.border(isDark);

    final subtitleText = isRoot
        ? '${member.gender == Gender.female ? 'الأم الجامعة' : 'الجد المؤسس'} · ${meta.lineageCode}'
        : member.isDeceased
            ? '${meta.lineageCode} · ${member.gender.deceasedHonorific}'
            : '${meta.lineageCode} · ${meta.activeBranchName}';

    final showSecondParentTag = (meta.parentHasMultipleSpouses ||
            meta.isMaternalHalfBranch ||
            meta.motherLinkedFamilyName != null) &&
        meta.motherName != null &&
        meta.motherName!.isNotEmpty;
    final motherColor = meta.motherBadgeColor ?? AppColors.rose;
    final secondParentText = meta.isMaternalHalfBranch
        ? '${meta.secondParentPrefix}: ${meta.motherName} · أخ لأم'
        : '${meta.secondParentPrefix}: ${meta.motherName}';

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: isDimmed ? 0.22 : 1.0,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: cardSurface,
            borderRadius: AppRadius.mdAll,
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.mdAll,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: borderColor,
                    width: isSelected
                        ? 2.0
                        : (isHighlighted
                            ? AppSizes.strokeActive
                            : AppSizes.strokeHairline),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Crisp top branch indicator bar
                    Container(
                      height: isRoot ? 4 : 3,
                      color: accentColor,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            // Uniform 32x32 square-rounded monogram
                            Container(
                              width: 32,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.20 : 0.10,
                                ),
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Text(
                                _initial,
                                style: AppTypography.body.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),

                            // Clean hierarchy
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    member.displayNameWithTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.body.copyWith(
                                      color: textColor,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.micro.copyWith(
                                      color: mutedColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (showSecondParentTag) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: motherColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            secondParentText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.micro.copyWith(
                                              color: motherColor,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else if (member.spouses.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          hasLinkedSpouse
                                              ? Icons.link_rounded
                                              : Icons.person_outline_rounded,
                                          size: 11,
                                          color: AppColors.rose,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            member.spouses.length == 1
                                                ? member.spouses.first.name
                                                : '${member.spouses.length} ${member.gender == Gender.female ? 'أزواج' : 'زوجات'}: ${member.spouses.first.name}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.micro.copyWith(
                                              color: AppColors.rose,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            const SizedBox(width: 4),
                            // Uniform 28x28 add button
                            InkWell(
                              onTap: onQuickAddChild,
                              borderRadius: AppRadius.smAll,
                              child: Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.subtle(isDark),
                                  borderRadius: AppRadius.smAll,
                                  border: Border.all(
                                    color: AppColors.border(isDark),
                                    width: AppSizes.strokeHairline,
                                  ),
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Disciplined Collapse / Expand Tag
          if (hasChildren)
            Positioned(
              bottom: isHorizontal ? null : -10,
              top: isHorizontal ? 32 : null,
              left: isHorizontal ? -12 : 0,
              right: isHorizontal ? null : 0,
              child: Center(
                child: GestureDetector(
                  onTap: onToggleCollapse,
                  child: Container(
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: isCollapsed ? accentColor : cardSurface,
                      borderRadius: AppRadius.smAll,
                      border: Border.all(
                        color: accentColor,
                        width: AppSizes.strokeHairline,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isCollapsed
                              ? Icons.expand_more_rounded
                              : Icons.expand_less_rounded,
                          size: 13,
                          color: isCollapsed ? Colors.white : accentColor,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          isCollapsed
                              ? '+${meta.totalDescendantsCount}'
                              : '${meta.directChildrenCount}',
                          style: AppTypography.micro.copyWith(
                            fontSize: 10,
                            color: isCollapsed ? Colors.white : accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
