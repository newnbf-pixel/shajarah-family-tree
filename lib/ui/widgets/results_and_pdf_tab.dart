import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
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
    final selectedStyle = controller.pdfTreeStyle;

    return ListView(
      padding: AppSpacing.pageWithFab,
      children: [
        // ---- Section 1: PDF Export & Chart Style Selector ----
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
                          'اختر شكل الرسم الشجري قبل المعاينة والطباعة',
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

              // Two equal-height visual style selector tiles: Rectangular vs Botanical Leaf Tree
              Row(
                children: [
                  Expanded(
                    child: _PdfStyleTile(
                      style: PdfTreeStyle.rectangular,
                      selected: selectedStyle == PdfTreeStyle.rectangular,
                      onTap: () =>
                          controller.setPdfTreeStyle(PdfTreeStyle.rectangular),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _PdfStyleTile(
                      style: PdfTreeStyle.botanicalLeaves,
                      selected: selectedStyle == PdfTreeStyle.botanicalLeaves,
                      onTap: () => controller
                          .setPdfTreeStyle(PdfTreeStyle.botanicalLeaves),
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
                label: Text(
                  'معاينة وطباعة PDF (${selectedStyle.shortLabel})',
                ),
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

/// Clean architectural visual preview tile for choosing Rectangular vs Botanical Leaf PDF style.
class _PdfStyleTile extends StatelessWidget {
  const _PdfStyleTile({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final PdfTreeStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brand = Theme.of(context).colorScheme.primary;

    return Material(
      color: selected
          ? brand.withValues(alpha: isDark ? 0.14 : 0.06)
          : AppColors.subtle(isDark),
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: selected ? brand : AppColors.border(isDark),
              width: selected ? AppSizes.strokeActive : AppSizes.strokeHairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Crisp vector schematic preview (uniform 56px height)
              SizedBox(
                height: 56,
                child: CustomPaint(
                  painter: _PdfStylePreviewPainter(
                    style: style,
                    accent: selected ? brand : AppColors.inkMuted(isDark),
                    isDark: isDark,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      style.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        color: selected ? brand : AppColors.ink(isDark),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: selected ? brand : AppColors.inkMuted(isDark),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                style == PdfTreeStyle.rectangular
                    ? 'بطاقات مستطيلة وخطوط'
                    : 'جذع وأغصان وأوراق',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.micro.copyWith(
                  color: AppColors.inkMuted(isDark),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PdfStylePreviewPainter extends CustomPainter {
  const _PdfStylePreviewPainter({
    required this.style,
    required this.accent,
    required this.isDark,
  });

  final PdfTreeStyle style;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    if (style == PdfTreeStyle.rectangular) {
      final linePaint = Paint()
        ..color = accent.withValues(alpha: 0.55)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;
      final fillPaint = Paint()
        ..color = accent.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = accent
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;

      // Top root rect
      final topRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 12), width: 34, height: 14),
        const Radius.circular(3),
      );
      canvas.drawRRect(topRect, fillPaint);
      canvas.drawRRect(topRect, borderPaint);

      // Orthogonal connector
      final leftX = cx - 28;
      final rightX = cx + 28;
      final path = Path()
        ..moveTo(cx, 19)
        ..lineTo(cx, 28)
        ..moveTo(leftX, 28)
        ..lineTo(rightX, 28)
        ..moveTo(leftX, 28)
        ..lineTo(leftX, 37)
        ..moveTo(rightX, 28)
        ..lineTo(rightX, 37);
      canvas.drawPath(path, linePaint);

      // Two child rects
      for (final x in [leftX, rightX]) {
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, 44), width: 28, height: 13),
          const Radius.circular(3),
        );
        canvas.drawRRect(r, fillPaint);
        canvas.drawRRect(r, borderPaint);
      }
    } else {
      // Botanical leaf tree preview: trunk + curved branches + 3 pointed leaves
      final barkPaint = Paint()
        ..color = isDark ? const Color(0xFFB08968) : const Color(0xFF6B4426)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final twigPaint = Paint()
        ..color = isDark ? const Color(0xFFB08968) : const Color(0xFF6B4426)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final leafFill = Paint()
        ..color = accent.withValues(alpha: 0.20)
        ..style = PaintingStyle.fill;
      final leafStroke = Paint()
        ..color = accent
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;

      // Trunk & curving boughs
      final trunk = Path()
        ..moveTo(cx, 52)
        ..lineTo(cx, 30);
      canvas.drawPath(trunk, barkPaint);

      final branches = Path()
        ..moveTo(cx, 34)
        ..quadraticBezierTo(cx - 12, 30, cx - 22, 23)
        ..moveTo(cx, 34)
        ..quadraticBezierTo(cx + 12, 30, cx + 22, 23)
        ..moveTo(cx, 30)
        ..lineTo(cx, 16);
      canvas.drawPath(branches, twigPaint);

      void drawLeaf(Offset c, double rx, double ry) {
        final p = Path()
          ..moveTo(c.dx - rx, c.dy)
          ..quadraticBezierTo(c.dx, c.dy - ry * 1.4, c.dx + rx, c.dy)
          ..quadraticBezierTo(c.dx, c.dy + ry * 1.4, c.dx - rx, c.dy)
          ..close();
        canvas.drawPath(p, leafFill);
        canvas.drawPath(p, leafStroke);
      }

      drawLeaf(Offset(cx, 10), 15, 7);
      drawLeaf(Offset(cx - 24, 24), 14, 6.5);
      drawLeaf(Offset(cx + 24, 24), 14, 6.5);
    }
  }

  @override
  bool shouldRepaint(covariant _PdfStylePreviewPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.accent != accent ||
      oldDelegate.isDark != isDark;
}
