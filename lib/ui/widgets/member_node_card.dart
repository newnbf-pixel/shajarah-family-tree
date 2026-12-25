import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';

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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = isDark ? const Color(0xFF1A282D) : Colors.white;
    final textColor = isDark ? const Color(0xFFF1F5F4) : const Color(0xFF162529);
    final mutedColor =
        isDark ? const Color(0xFF9FB0B4) : const Color(0xFF5D6F74);

    final isRoot = meta.generation == 1;
    final isAnchor = meta.generation == 2 || member.isBranchAnchor;
    final hasChildren = meta.directChildrenCount > 0;

    final borderColor = isSelected
        ? accentColor
        : isHighlighted
            ? const Color(0xFFD49A2A)
            : accentColor.withValues(alpha: isDark ? 0.55 : 0.35);

    final borderWidth = isSelected ? 2.4 : (isHighlighted ? 2.0 : 1.2);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: isDimmed ? 0.22 : 1.0,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                decoration: BoxDecoration(
                  color: cardSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: borderWidth),
                  boxShadow: [
                    BoxShadow(
                      color: (isSelected || isHighlighted
                              ? accentColor
                              : Colors.black)
                          .withValues(
                              alpha: isSelected
                                  ? 0.28
                                  : (isHighlighted ? 0.20 : 0.08)),
                      blurRadius: isSelected ? 14 : 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top branch identity header bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.24 : 0.12,
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: accentColor.withValues(alpha: 0.20),
                            width: 0.8,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            meta.lineageCode,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? accentColor.withValues(alpha: 0.95)
                                  : accentColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isRoot
                                  ? 'الجد المؤسس'
                                  : isAnchor
                                      ? meta.activeBranchName
                                      : 'الجيل ${meta.generation}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: mutedColor,
                              ),
                            ),
                          ),
                          if (isRoot)
                            const Icon(
                              Icons.workspace_premium_rounded,
                              size: 14,
                              color: Color(0xFFD49A2A),
                            )
                          else if (isAnchor)
                            Icon(
                              Icons.bookmark_rounded,
                              size: 13,
                              color: accentColor,
                            ),
                        ],
                      ),
                    ),

                    // Main member body
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                        child: Row(
                          children: [
                            // Avatar circle
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.25 : 0.13,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.65),
                                  width: 1.4,
                                ),
                              ),
                              child: Icon(
                                member.gender == Gender.female
                                    ? Icons.person_2_rounded
                                    : Icons.person_rounded,
                                size: 20,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Name & metadata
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
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      if (member.lifespanText.isNotEmpty)
                                        Flexible(
                                          child: Text(
                                            member.lifespanText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: member.isDeceased
                                                  ? const Color(0xFFB45309)
                                                  : mutedColor,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      if (member.city != null &&
                                          member.city!.isNotEmpty &&
                                          member.lifespanText.isEmpty)
                                        Flexible(
                                          child: Text(
                                            member.city!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: mutedColor,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (member.spouses.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.favorite_rounded,
                                          size: 10,
                                          color: Colors.pink.shade400,
                                        ),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            member.spouses.length == 1
                                                ? member.spouses.first.name
                                                : '${member.spouses.first.name} (+${member.spouses.length - 1})',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              color: mutedColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            // Quick add child button
                            InkWell(
                              onTap: onQuickAddChild,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 16,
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

          // Expand / Collapse Subtree Pill positioned on the outgoing edge
          if (hasChildren)
            Positioned(
              bottom: isHorizontal ? null : -12,
              top: isHorizontal ? 38 : null,
              left: isHorizontal ? -14 : 0,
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
                      border: Border.all(color: accentColor, width: 1.3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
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
                              ? Icons.unfold_more_rounded
                              : Icons.unfold_less_rounded,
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
