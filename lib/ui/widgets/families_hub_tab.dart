import 'package:material_ui/material_ui.dart';

import '../../engine/branch_intelligence.dart';
import '../../engine/family_linker_engine.dart';
import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';

class FamiliesHubTab extends StatelessWidget {
  const FamiliesHubTab({
    super.key,
    required this.controller,
    required this.onCreateFamily,
    required this.onOpenFamilyTree,
    required this.onLinkFamilies,
    required this.onLinkByMother,
    required this.onImportBackup,
    this.onQuickBackupAll,
  });

  final FamilyTreeController controller;
  final VoidCallback onCreateFamily;
  final ValueChanged<String> onOpenFamilyTree;
  final void Function({
    List<String> initialFamilyIds,
    FamilyMergeStrategy? strategy,
    String? targetMemberId,
    String? initialSharedMotherName,
  }) onLinkFamilies;
  final void Function({
    List<String> preselectedFamilyIds,
    String? initialMotherName,
  }) onLinkByMother;
  final VoidCallback onImportBackup;
  final VoidCallback? onQuickBackupAll;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final families = controller.families;
    final settings = controller.settings;

    if (families.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surface(isDark),
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(
                        color: AppColors.border(isDark),
                        width: AppSizes.strokeHairline,
                      ),
                    ),
                    child: Icon(
                      Icons.account_tree_outlined,
                      size: 30,
                      color: primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'ابدأ ببناء شجرة عائلتك',
                  textAlign: TextAlign.center,
                  style: AppTypography.titleLg.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'أنشئ عائلة جديدة ووسّعها تدريجياً إلى شجرة كاملة، أو اربط عدة عوائل عند تشابه الجذر أو عبر أم مشتركة.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyRegular.copyWith(
                    color: AppColors.inkMuted(isDark),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  onPressed: onCreateFamily,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('إنشاء عائلة جديدة'),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: onImportBackup,
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('استيراد نسخة احتياطية (JSON)'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final rootMatches =
        settings.notifyRootMatches ? controller.rootMatchGroups : const [];
    final motherMatches = settings.notifyMotherMatches
        ? controller.sharedMotherMatchGroups
        : const [];
    final crossMatches =
        settings.notifyCrossMatches ? controller.crossFamilyMatches : const [];

    return ListView(
      padding: AppSpacing.pageWithFab,
      children: [
        // Uniform primary actions row
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onCreateFamily,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('عائلة جديدة'),
              ),
            ),
            if (families.length >= 2) ...[
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => onLinkFamilies(),
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: const Text('ربط عوائل'),
                ),
              ),
            ],
          ],
        ),

        if (families.length >= 2) ...[
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => onLinkByMother(),
              icon: const Icon(
                Icons.diversity_3_outlined,
                size: 18,
                color: AppColors.rose,
              ),
              label: const Text('ربط عوائل بأم واحدة (إخوة لأم)'),
            ),
          ),
        ],

        // Optional backup reminder when enabled in Notifications settings
        if (controller.shouldShowBackupReminder && onQuickBackupAll != null) ...[
          const SizedBox(height: AppSpacing.md),
          _NoticeCard(
            accentColor: AppColors.brass,
            title: 'تذكير النسخ الاحتياطي',
            body:
                'أجريت تعديلات جديدة على العوائل. يُنصح بحفظ نسخة احتياطية للاحتفاظ ببياناتك بأمان.',
            actionLabel: 'نسخ احتياطي الآن',
            onAction: onQuickBackupAll!,
          ),
        ],

        // Structured architectural suggestion notices (controlled by Notifications settings)
        for (final mGroup in motherMatches) ...[
          const SizedBox(height: AppSpacing.lg),
          _NoticeCard(
            accentColor: AppColors.rose,
            title: 'أم مشتركة: ${mGroup.displayMotherName}',
            body:
                'تشترك ${mGroup.familyIds.length} عوائل (${mGroup.familyIds.map((id) => controller.familyById(id)?.familyName ?? '').join('، ')}) في أم واحدة.',
            actionLabel: 'ربط بالأم',
            onAction: () => onLinkByMother(
              preselectedFamilyIds: mGroup.familyIds,
              initialMotherName: mGroup.displayMotherName,
            ),
          ),
        ],

        for (final group in rootMatches) ...[
          const SizedBox(height: AppSpacing.md),
          _NoticeCard(
            accentColor: primary,
            title: 'تشابه في الجذر: ${group.displayRootName}',
            body:
                'تتطابق ${group.familyIds.length} عوائل (${group.familyIds.map((id) => controller.familyById(id)?.familyName ?? '').join('، ')}) في اسم الجذر.',
            actionLabel: 'دمج الشجرتين',
            onAction: () => onLinkFamilies(
              initialFamilyIds: group.familyIds,
              strategy: FamilyMergeStrategy.unifySameRoot,
            ),
          ),
        ],

        for (final match in crossMatches.take(2)) ...[
          const SizedBox(height: AppSpacing.md),
          Builder(
            builder: (context) {
              final src = controller.familyById(match.sourceFamilyId);
              final dst = controller.familyById(match.targetFamilyId);
              if (src == null || dst == null) return const SizedBox.shrink();
              return _NoticeCard(
                accentColor: AppColors.brass,
                title: 'ارتباط محتمل بين عائلتين',
                body:
                    'جذر «${src.familyName}» يطابق «${match.matchedName}» داخل «${dst.familyName}».',
                actionLabel: 'ربط الآن',
                onAction: () => onLinkFamilies(
                  initialFamilyIds: [dst.id, src.id],
                  strategy: FamilyMergeStrategy.attachUnderMember,
                  targetMemberId: match.targetMemberId,
                ),
              );
            },
          ),
        ],

        const SizedBox(height: AppSpacing.xl),

        // Uniform section label
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'العوائل المحفوظة',
              style: AppTypography.caption.copyWith(
                color: AppColors.inkMuted(isDark),
              ),
            ),
            Text(
              '${families.length}',
              style: AppTypography.caption.copyWith(
                color: AppColors.inkMuted(isDark),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        for (final fam in families) ...[
          _FamilyCard(
            family: fam,
            isActive: controller.document.id == fam.id,
            onOpen: () => onOpenFamilyTree(fam.id),
            onLinkByMother: families.length >= 2
                ? () => onLinkByMother(preselectedFamilyIds: [fam.id])
                : null,
            onDelete: () => _confirmDeleteFamily(context, fam),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  Future<void> _confirmDeleteFamily(
    BuildContext context,
    FamilyTreeDocument fam,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف العائلة', style: AppTypography.titleMd),
        content: Text(
          'هل تريد حذف «${fam.familyName}» (${fam.rootLineageCount} فرد) نهائياً؟',
          style: AppTypography.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      controller.deleteFamily(fam.id);
    }
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.accentColor,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  final Color accentColor;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.mdAll,
        border: Border.all(
          color: AppColors.border(isDark),
          width: AppSizes.strokeHairline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accentColor),
            Expanded(
              child: Padding(
                padding: AppSpacing.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.body.copyWith(
                        color: AppColors.ink(isDark),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      body,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.inkMuted(isDark),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: SizedBox(
                        height: AppSizes.compactButtonHeight,
                        child: OutlinedButton(
                          onPressed: onAction,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, AppSizes.compactButtonHeight),
                            foregroundColor: accentColor,
                            side: BorderSide(color: accentColor),
                          ),
                          child: Text(actionLabel),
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
    );
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({
    required this.family,
    required this.isActive,
    required this.onOpen,
    required this.onDelete,
    this.onLinkByMother,
  });

  final FamilyTreeDocument family;
  final bool isActive;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final VoidCallback? onLinkByMother;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final intel = BranchIntelligence(document: family);
    final stats = intel.computeStatistics();
    final rootName = family.rootMember?.displayNameWithTitle ?? '-';
    final brand = Theme.of(context).colorScheme.primary;

    return Material(
      color: AppColors.surface(isDark),
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onOpen,
        borderRadius: AppRadius.mdAll,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: isActive ? brand : AppColors.border(isDark),
              width: isActive ? AppSizes.strokeActive : AppSizes.strokeHairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: AppSpacing.card,
                child: Row(
                  children: [
                    Container(
                      width: AppSizes.iconBox,
                      height: AppSizes.iconBox,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isActive
                            ? brand.withValues(alpha: 0.12)
                            : AppColors.subtle(isDark),
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(
                        Icons.account_tree_outlined,
                        size: 20,
                        color: isActive ? brand : AppColors.inkMuted(isDark),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  family.familyName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.titleMd.copyWith(
                                    color: AppColors.ink(isDark),
                                  ),
                                ),
                              ),
                              if (isActive) ...[
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: brand.withValues(alpha: 0.12),
                                    borderRadius: AppRadius.smAll,
                                  ),
                                  child: Text(
                                    'مفتوحة',
                                    style: AppTypography.micro.copyWith(
                                      color: brand,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'الجذر: $rootName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.inkMuted(isDark),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onLinkByMother != null)
                      IconButton(
                        tooltip: 'ربط بأم واحدة',
                        onPressed: onLinkByMother,
                        icon: Icon(
                          Icons.diversity_3_outlined,
                          size: 20,
                          color: AppColors.inkMuted(isDark),
                        ),
                      ),
                    IconButton(
                      tooltip: 'حذف العائلة',
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: AppColors.inkMuted(isDark),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppColors.border(isDark)),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    _InlineStat(label: 'الأفراد', value: '${stats.totalMembers}'),
                    _VerticalHairline(isDark: isDark),
                    _InlineStat(
                      label: 'الأجيال',
                      value: '${stats.totalGenerations}',
                    ),
                    _VerticalHairline(isDark: isDark),
                    _InlineStat(label: 'الفروع', value: '${stats.totalBranches}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: AppTypography.body.copyWith(
              color: AppColors.ink(isDark),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.inkMuted(isDark),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalHairline extends StatelessWidget {
  const _VerticalHairline({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.strokeHairline,
      height: 16,
      color: AppColors.border(isDark),
    );
  }
}
