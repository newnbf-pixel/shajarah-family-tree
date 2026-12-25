import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../theme/app_theme.dart';

/// Minimalist, balanced pedigree node card with clean centered typography
/// and zero visual clutter (respects all user Display Settings).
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
    required this.settings,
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
  final AppSettings settings;
  final VoidCallback onTap;
  final VoidCallback onQuickAddChild;
  final VoidCallback onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = AppColors.surface(isDark);
    final textColor = AppColors.ink(isDark);
    final mutedColor = AppColors.inkMuted(isDark);
    final scale = settings.displayDensity.scaleFactor;

    final isRoot = meta.generation == 1;
    final hasChildren = meta.directChildrenCount > 0;

    final borderColor = isSelected
        ? accentColor
        : isHighlighted
            ? AppColors.brass
            : AppColors.border(isDark);

    // Build clean single-line optional secondary detail
    final showSecondParent = settings.showMotherAndSpouseInfo &&
        (meta.parentHasMultipleSpouses ||
            meta.isMaternalHalfBranch ||
            meta.motherLinkedFamilyName != null) &&
        meta.motherName != null &&
        meta.motherName!.isNotEmpty;

    String? secondaryText;
    Color secondaryColor = mutedColor;

    if (showSecondParent) {
      secondaryText = meta.isMaternalHalfBranch
          ? '${meta.secondParentPrefix}: ${meta.motherName} · لأم'
          : '${meta.secondParentPrefix}: ${meta.motherName}';
      secondaryColor = meta.motherBadgeColor ?? AppColors.rose;
    } else if (settings.showMotherAndSpouseInfo && member.spouses.isNotEmpty) {
      secondaryText = member.spouses.length == 1
          ? member.spouses.first.name
          : '${member.spouses.length} ${member.gender == Gender.female ? 'أزواج' : 'زوجات'}';
      secondaryColor = AppColors.rose;
    } else if (settings.showLifespanYears && member.lifespanText.isNotEmpty) {
      secondaryText = member.lifespanText;
      secondaryColor = member.isDeceased ? AppColors.brass : mutedColor;
    } else if (member.isDeceased) {
      secondaryText = member.gender.deceasedHonorific;
      secondaryColor = mutedColor;
    }

    final headerTag = isRoot
        ? (member.gender == Gender.female ? 'الأم الجامعة' : 'الجد المؤسس')
        : (settings.showLineageCodes ? meta.lineageCode : null);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: isDimmed ? 0.22 : 1.0,
      child: Material(
        color: cardSurface,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          onTap: onTap,
          onLongPress: hasChildren ? onToggleCollapse : onQuickAddChild,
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
                // Subtle 2.5px top accent line
                Container(
                  height: isRoot ? 3.5 : 2.5,
                  color: accentColor,
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10 * scale,
                            vertical: 4,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (headerTag != null) ...[
                                Text(
                                  headerTag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.micro.copyWith(
                                    fontSize: (10 * scale).clamp(9.0, 12.0),
                                    color: isRoot ? accentColor : mutedColor,
                                    fontWeight: isRoot
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 1),
                              ],
                              Text(
                                member.displayNameWithTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: AppTypography.body.copyWith(
                                  fontSize: (14 * scale).clamp(12.0, 16.5),
                                  color: textColor,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                ),
                              ),
                              if (secondaryText != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  secondaryText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.micro.copyWith(
                                    fontSize: (10 * scale).clamp(9.0, 12.0),
                                    color: secondaryColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // Discreet inline collapse toggle inside corner (never overflows card bounds!)
                      if (hasChildren)
                        PositionedDirectional(
                          bottom: 3,
                          start: 4,
                          child: GestureDetector(
                            onTap: onToggleCollapse,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: isCollapsed
                                    ? accentColor
                                    : AppColors.subtle(isDark),
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Text(
                                isCollapsed
                                    ? '+${meta.totalDescendantsCount}'
                                    : '${meta.directChildrenCount}',
                                style: AppTypography.micro.copyWith(
                                  fontSize: 9.5,
                                  color: isCollapsed
                                      ? Colors.white
                                      : mutedColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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
