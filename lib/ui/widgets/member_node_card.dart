import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';

/// Clean, uncluttered, high-readability family member card designed for mobile screens.
/// Displays a crisp color-coded mother badge when a child's father has 2+ wives,
/// and shows intra-family marriage indicators clearly.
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
    final cardSurface = isDark ? const Color(0xFF161B22) : Colors.white;
    final textColor = isDark ? const Color(0xFFF0F6FC) : const Color(0xFF0F172A);
    final mutedColor =
        isDark ? const Color(0xFF8B949E) : const Color(0xFF64748B);

    final isRoot = meta.generation == 1;
    final hasChildren = meta.directChildrenCount > 0;
    final hasLinkedSpouse =
        member.spouses.any((s) => s.isLinkedToMember);

    final borderColor = isSelected
        ? accentColor
        : isHighlighted
            ? const Color(0xFFC28E2C)
            : (isDark ? const Color(0xFF30363D) : const Color(0xFFE2E8F0));

    final subtitleText = isRoot
        ? '${member.gender == Gender.female ? 'الأم الجامعة' : 'الجد المؤسس'} • ${meta.lineageCode}'
        : member.isDeceased
            ? '${meta.lineageCode} • ${member.gender.deceasedHonorific}'
            : '${meta.lineageCode} • ${meta.activeBranchName}';

    // Show second parent pill when parent has 2+ spouses, maternal half-branch, OR mother linked from another family!
    final showSecondParentPill = (meta.parentHasMultipleSpouses ||
            meta.isMaternalHalfBranch ||
            meta.motherLinkedFamilyName != null) &&
        meta.motherName != null &&
        meta.motherName!.isNotEmpty;
    final motherColor = meta.motherBadgeColor ?? Colors.pink.shade400;
    final secondParentText = meta.isMaternalHalfBranch
        ? '${meta.secondParentPrefix}: ${meta.motherName} • أخ لأم'
        : '${meta.secondParentPrefix}: ${meta.motherName}';

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isDimmed ? 0.20 : 1.0,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  color: cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    width: isSelected ? 2.2 : (isHighlighted ? 1.8 : 1.0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isSelected ? accentColor : Colors.black)
                          .withValues(alpha: isSelected ? 0.22 : 0.06),
                      blurRadius: isSelected ? 16 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Crisp top branch color bar
                    Container(
                      height: isRoot ? 5 : 4,
                      color: accentColor,
                    ),

                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            // Personal Arabic monogram avatar
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(
                                      alpha: isDark ? 0.22 : 0.12,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    _initial,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: accentColor,
                                    ),
                                  ),
                                ),
                                if (isRoot)
                                  Positioned(
                                    top: -4,
                                    right: -4,
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFC28E2C),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: cardSurface,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.star_rounded,
                                        size: 10,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 8),

                            // Clean Name, metadata & mother/father/spouse line
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    member.displayNameWithTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: mutedColor,
                                    ),
                                  ),
                                  if (showSecondParentPill) ...[
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: motherColor.withValues(
                                          alpha: isDark ? 0.22 : 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 5.5,
                                            height: 5.5,
                                            decoration: BoxDecoration(
                                              color: motherColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              secondParentText,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 9.0,
                                                fontWeight: FontWeight.w800,
                                                color: motherColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ] else if (member.spouses.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(
                                          hasLinkedSpouse
                                              ? Icons.link_rounded
                                              : Icons.favorite_rounded,
                                          size: 10,
                                          color: Colors.pink.shade400,
                                        ),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            member.spouses.length == 1
                                                ? member.spouses.first.name
                                                : '${member.spouses.length} ${member.gender == Gender.female ? 'أزواج' : 'زوجات'}: ${member.spouses.first.name}...',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 9.2,
                                              color: Colors.pink.shade400,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            // Minimal Quick Add Child button
                            InkWell(
                              onTap: onQuickAddChild,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 25,
                                height: 25,
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 15.5,
                                  color: accentColor,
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

          // Clean Expand / Collapse Pill
          if (hasChildren)
            Positioned(
              bottom: isHorizontal ? null : -11,
              top: isHorizontal ? 32 : null,
              left: isHorizontal ? -13 : 0,
              right: isHorizontal ? null : 0,
              child: Center(
                child: GestureDetector(
                  onTap: onToggleCollapse,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isCollapsed ? accentColor : cardSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: accentColor, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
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
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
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
