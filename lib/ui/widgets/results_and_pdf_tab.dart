import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';
import '../pdf_preview_screen.dart';

class ResultsAndPdfTab extends StatelessWidget {
  const ResultsAndPdfTab({
    super.key,
    required this.controller,
    required this.onCreateFamily,
    required this.onOpenKinship,
    required this.onOpenBranchManager,
    required this.onJumpToBranch,
    required this.onImportBackup,
  });

  final FamilyTreeController controller;
  final VoidCallback onCreateFamily;
  final VoidCallback onOpenKinship;
  final VoidCallback onOpenBranchManager;
  final ValueChanged<String> onJumpToBranch;
  final VoidCallback onImportBackup;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brand = Theme.of(context).colorScheme.primary;

    if (!controller.hasActiveFamily) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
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
                      border: Border.all(color: AppColors.border(isDark)),
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 28,
                      color: AppColors.inkMuted(isDark),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'لا توجد نتائج للعرض بعد',
                  textAlign: TextAlign.center,
                  style: AppTypography.titleMd.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'أنشئ عائلة أولاً لعرض الإحصائيات وتصدير الشجرة بصيغة PDF.',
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
              ],
            ),
          ),
        ),
      );
    }

    final stats = controller.intel.computeStatistics();
    final branches = controller.intel.branches;

    return ListView(
      padding: AppSpacing.pageWithFab,
      children: [
        // ---- Section 1: PDF Export ----
        Text(
          'تصدير وطباعة PDF',
          style: AppTypography.caption.copyWith(
            color: AppColors.inkMuted(isDark),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: AppSpacing.card,
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: AppColors.border(isDark),
              width: AppSizes.strokeHairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: AppSizes.iconBox,
                    height: AppSizes.iconBox,
                    decoration: BoxDecoration(
                      color: brand.withValues(alpha: 0.10),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      color: brand,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.document.familyName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMd.copyWith(
                            color: AppColors.ink(isDark),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'تقرير PDF يشمل الإحصائيات والمخطط الشجري وسجل الأنساب',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.inkMuted(isDark),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PdfPreviewScreen(controller: controller),
                    ),
                  );
                },
                icon: const Icon(Icons.print_outlined, size: 19),
                label: const Text('معاينة وطباعة / مشاركة PDF'),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        // ---- Section 2: Unified Architectural Metrics Panel (No Rainbow Grid) ----
        Text(
          'ملخص الشجرة',
          style: AppTypography.caption.copyWith(
            color: AppColors.inkMuted(isDark),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: AppColors.border(isDark),
              width: AppSizes.strokeHairline,
            ),
          ),
          child: Column(
            children: [
              IntrinsicHeight(
                child: Row(
                  children: [
                    _MetricCell(
                      label: 'إجمالي الأفراد',
                      value: '${stats.totalMembers}',
                    ),
                    VerticalDivider(width: 1, color: AppColors.border(isDark)),
                    _MetricCell(
                      label: 'عدد الأجيال',
                      value: '${stats.totalGenerations}',
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppColors.border(isDark)),
              IntrinsicHeight(
                child: Row(
                  children: [
                    _MetricCell(
                      label: 'الفروع المميزة',
                      value: '${stats.totalBranches}',
                    ),
                    VerticalDivider(width: 1, color: AppColors.border(isDark)),
                    _MetricCell(
                      label: 'أحياء / متوفون',
                      value: '${stats.livingCount} / ${stats.deceasedCount}',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Uniform secondary tools row
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenKinship,
                icon: const Icon(Icons.hub_outlined, size: 18),
                label: const Text('حاسبة القرابة'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenBranchManager,
                icon: const Icon(Icons.palette_outlined, size: 18),
                label: const Text('إدارة الفروع'),
              ),
            ),
          ],
        ),

        if (branches.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            'الفروع المميزة',
            style: AppTypography.caption.copyWith(
              color: AppColors.inkMuted(isDark),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface(isDark),
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border(isDark)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < branches.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, color: AppColors.border(isDark)),
                  InkWell(
                    onTap: () => onJumpToBranch(branches[i].anchorId),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: branches[i].color.withValues(alpha: 0.12),
                              borderRadius: AppRadius.smAll,
                            ),
                            child: Text(
                              branches[i].lineageCode,
                              style: AppTypography.micro.copyWith(
                                color: branches[i].color,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  branches[i].title,
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.ink(isDark),
                                  ),
                                ),
                                Text(
                                  '${branches[i].memberCount} فرد · ${branches[i].maxDepth} أجيال',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.inkMuted(isDark),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_left_rounded,
                            size: 20,
                            color: AppColors.inkMuted(isDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: AppSpacing.xl),

        // Generations distribution
        Text(
          'التوزيع عبر الأجيال',
          style: AppTypography.caption.copyWith(
            color: AppColors.inkMuted(isDark),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: AppSpacing.card,
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.border(isDark)),
          ),
          child: Column(
            children: [
              for (final entry in stats.membersByGeneration.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        child: Text(
                          'الجيل ${entry.key}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.ink(isDark),
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: AppRadius.smAll,
                          child: LinearProgressIndicator(
                            value: stats.totalMembers == 0
                                ? 0
                                : entry.value / stats.totalMembers,
                            minHeight: 8,
                            color: brand,
                            backgroundColor: AppColors.subtle(isDark),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${entry.value}',
                          textAlign: TextAlign.end,
                          style: AppTypography.body.copyWith(
                            color: AppColors.ink(isDark),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        // Backup & Restore
        Text(
          'النسخ الاحتياطي',
          style: AppTypography.caption.copyWith(
            color: AppColors.inkMuted(isDark),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: AppColors.surface(isDark),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
            side: BorderSide(
              color: AppColors.border(isDark),
              width: AppSizes.strokeHairline,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  Icons.copy_all_outlined,
                  size: 20,
                  color: AppColors.inkMuted(isDark),
                ),
                title: Text(
                  'نسخ احتياطي لهذه العائلة (JSON)',
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: controller.exportJsonPretty()),
                  );
                  controller.markBackupCompleted();
                  if (context.mounted && controller.settings.showActionToasts) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم نسخ النسخة الاحتياطية للحافظة بنجاح.'),
                      ),
                    );
                  }
                },
              ),
              Divider(height: 1, color: AppColors.border(isDark)),
              ListTile(
                leading: Icon(
                  Icons.download_outlined,
                  size: 20,
                  color: AppColors.inkMuted(isDark),
                ),
                title: Text(
                  'استيراد عائلة من نسخة احتياطية (JSON)',
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                onTap: onImportBackup,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: AppTypography.titleLg.copyWith(
                color: AppColors.ink(isDark),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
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
    );
  }
}
