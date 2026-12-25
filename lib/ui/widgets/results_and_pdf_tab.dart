import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';
import '../pdf_preview_screen.dart';

class ResultsAndPdfTab extends StatefulWidget {
  const ResultsAndPdfTab({
    super.key,
    required this.controller,
    required this.onCreateFamily,
    required this.onOpenKinship,
    required this.onOpenBranchManager,
    required this.onJumpToBranch,
    required this.onOpenMember,
    required this.onImportBackup,
  });

  final FamilyTreeController controller;
  final VoidCallback onCreateFamily;
  final VoidCallback onOpenKinship;
  final VoidCallback onOpenBranchManager;
  final ValueChanged<String> onJumpToBranch;
  final ValueChanged<String> onOpenMember;
  final VoidCallback onImportBackup;

  @override
  State<ResultsAndPdfTab> createState() => _ResultsAndPdfTabState();
}

class _ResultsAndPdfTabState extends State<ResultsAndPdfTab> {
  /// Toggle inside the Grandchildren section: true = grouped by grandparent, false = flat grandchild->grandparents list.
  bool _groupGrandchildrenByGrandparent = true;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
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
                  onPressed: widget.onCreateFamily,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('إنشاء عائلة جديدة'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final stats = controller.intel.computeStatistics(
      allFamilies: controller.families,
    );
    final branches = controller.intel.branches;

    final totalChildren = stats.sonsCount + stats.daughtersCount;
    final sonsPercent =
        totalChildren == 0 ? 0 : ((stats.sonsCount / totalChildren) * 100).round();
    final daughtersPercent = totalChildren == 0 ? 0 : (100 - sonsPercent);

    final totalMarriages =
        stats.intraFamilyMarriagesCount + stats.externalMarriagesCount;
    final intraPercent = totalMarriages == 0
        ? 0
        : ((stats.intraFamilyMarriagesCount / totalMarriages) * 100).round();

    return ListView(
      padding: AppSpacing.pageWithFab,
      children: [
        // ---- Section 1: PDF Export ----
        const _SectionHeading(title: 'تصدير وطباعة PDF'),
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
                          'تقرير PDF يشمل الإحصائيات التفصيلية والمخطط الشجري وسجل الأنساب',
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

        // ---- Section 2: Unified Architectural Metrics Panel ----
        const _SectionHeading(title: 'ملخص العائلة'),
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
                      label: 'الأحفاد',
                      value: '${stats.totalGrandchildren}',
                    ),
                    VerticalDivider(width: 1, color: AppColors.border(isDark)),
                    _MetricCell(
                      label: 'أحياء / متوفون',
                      value: '${stats.livingCount} / ${stats.deceasedCount}',
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppColors.border(isDark)),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  stats.externalMarriagesCount > 0
                      ? 'يُحسب من يعود إلى الجذر المؤسس فقط — الزوجات والأزواج من خارج العائلة (${stats.externalMarriagesCount}) غير محسوبين ضمن أفراد الشجرة.'
                      : 'يُحسب في إجمالي الأفراد من يعود إلى الجذر المؤسس فقط (لا تُحسب الزوجات من خارج العائلة).',
                  style: AppTypography.micro.copyWith(
                    color: AppColors.inkMuted(isDark),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.onOpenKinship,
                icon: const Icon(Icons.hub_outlined, size: 18),
                label: const Text('حاسبة القرابة'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.onOpenBranchManager,
                icon: const Icon(Icons.palette_outlined, size: 18),
                label: const Text('إدارة الفروع'),
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ============================================================
        // 3. إحصائية الأبناء والبنات (Sons & Daughters)
        // ============================================================
        const _SectionHeading(title: 'إحصائية الأبناء والبنات'),
        const SizedBox(height: AppSpacing.sm),
        _BorderedMaterialCard(
          children: [
            IntrinsicHeight(
              child: Row(
                children: [
                  _MetricCell(
                    label: 'الأبناء (ذكور) · $sonsPercent%',
                    value: '${stats.sonsCount}',
                    valueColor: brand,
                  ),
                  VerticalDivider(width: 1, color: AppColors.border(isDark)),
                  _MetricCell(
                    label: 'البنات (إناث) · $daughtersPercent%',
                    value: '${stats.daughtersCount}',
                    valueColor: AppColors.rose,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.border(isDark)),
            Padding(
              padding: AppSpacing.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Clean dual proportion bar
                  ClipRRect(
                    borderRadius: AppRadius.smAll,
                    child: SizedBox(
                      height: 8,
                      child: totalChildren == 0
                          ? Container(color: AppColors.subtle(isDark))
                          : Row(
                              children: [
                                if (stats.sonsCount > 0)
                                  Expanded(
                                    flex: stats.sonsCount,
                                    child: Container(color: brand),
                                  ),
                                if (stats.daughtersCount > 0)
                                  Expanded(
                                    flex: stats.daughtersCount,
                                    child: Container(color: AppColors.rose),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'إجمالي العائلة شاملةً الجذر: ${stats.maleCount} ذكور · ${stats.femaleCount} إناث',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.inkMuted(isDark),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            if (stats.genderByGeneration.isNotEmpty) ...[
              Divider(height: 1, color: AppColors.border(isDark)),
              Padding(
                padding: AppSpacing.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'التوزيع حسب الأجيال',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.inkMuted(isDark),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final g in stats.genderByGeneration)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 64,
                              child: Text(
                                'الجيل ${g.generation}',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.ink(isDark),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${g.sonsCount} ذكور · ${g.daughtersCount} إناث',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.inkMuted(isDark),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            Text(
                              '${g.total}',
                              style: AppTypography.body.copyWith(
                                color: AppColors.ink(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (stats.childrenByParent.isNotEmpty) ...[
              Divider(height: 1, color: AppColors.border(isDark)),
              ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                title: Text(
                  'توزيع الأبناء والبنات حسب الآباء والأمهات (${stats.childrenByParent.length})',
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                children: [
                  for (var i = 0; i < stats.childrenByParent.length; i++) ...[
                    Divider(height: 1, color: AppColors.border(isDark)),
                    _buildParentChildrenTile(
                      stats.childrenByParent[i],
                      isDark,
                      brand,
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ============================================================
        // 4. إحصائية الأحفاد وتحديد جدودهم (Grandchildren & Grandparents)
        // ============================================================
        _SectionHeading(
          title: 'إحصائية الأحفاد وتحديد جدودهم',
          trailing: '${stats.totalGrandchildren} حفيد',
        ),
        const SizedBox(height: AppSpacing.sm),
        _BorderedMaterialCard(
          children: [
            if (stats.grandchildRecords.isEmpty)
              Padding(
                padding: AppSpacing.card,
                child: Text(
                  'لا يوجد أحفاد مسجلون بعد. عند إضافة الجيل الثالث أو ربط أم من عائلة أخرى سيظهر كل حفيد وتحديد جده هنا تلقائياً.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted(isDark),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              )
            else ...[
              Padding(
                padding: AppSpacing.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'عدد الأجداد الذين لهم أحفاد: ${stats.grandparentSummaries.length}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.ink(isDark),
                          ),
                        ),
                        Text(
                          'إجمالي الأحفاد: ${stats.totalGrandchildren}',
                          style: AppTypography.caption.copyWith(
                            color: brand,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: true,
                            label: Text('حسب الأجداد'),
                          ),
                          ButtonSegment(
                            value: false,
                            label: Text('كل حفيد وجدوده'),
                          ),
                        ],
                        selected: {_groupGrandchildrenByGrandparent},
                        onSelectionChanged: (sel) => setState(
                          () => _groupGrandchildrenByGrandparent = sel.first,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_groupGrandchildrenByGrandparent)
                for (final gp in stats.grandparentSummaries) ...[
                  Divider(height: 1, color: AppColors.border(isDark)),
                  ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    title: Text(
                      gp.grandparent.displayNameWithTitle,
                      style: AppTypography.body.copyWith(
                        color: AppColors.ink(isDark),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${gp.totalGrandchildren} أحفاد (${gp.maleGrandchildrenCount} ذكور · ${gp.femaleGrandchildrenCount} إناث)',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.inkMuted(isDark),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    children: [
                      for (final rec in gp.directGrandchildren) ...[
                        Divider(height: 1, color: AppColors.border(isDark)),
                        ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          title: Text(
                            rec.grandchild.displayNameWithTitle,
                            style: AppTypography.body.copyWith(
                              color: AppColors.ink(isDark),
                            ),
                          ),
                          subtitle: Text(
                            '${rec.grandchild.gender == Gender.female ? 'ابنة' : 'ابن'} ${rec.parent.name}'
                            '${rec.maternalGrandparent != null && rec.maternalGrandparent!.id != gp.grandparent.id ? ' · الجد لأم: ${rec.maternalGrandparent!.name}' : ''}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.inkMuted(isDark),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: AppColors.inkMuted(isDark),
                          ),
                          onTap: () => widget.onOpenMember(rec.grandchild.id),
                        ),
                      ],
                    ],
                  ),
                ]
              else
                for (final rec in stats.grandchildRecords) ...[
                  Divider(height: 1, color: AppColors.border(isDark)),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.xs,
                    ),
                    title: Text(
                      rec.grandchild.displayNameWithTitle,
                      style: AppTypography.body.copyWith(
                        color: AppColors.ink(isDark),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (rec.paternalGrandparent != null)
                            _TagBadge(
                              label:
                                  '${rec.paternalGrandparent!.gender == Gender.female ? 'الجدة' : 'الجد'}: ${rec.paternalGrandparent!.name}',
                              color: brand,
                            ),
                          if (rec.maternalGrandparent != null)
                            _TagBadge(
                              label:
                                  'الجد لأم: ${rec.maternalGrandparent!.name}${rec.maternalGrandparentFamilyName != null ? ' (${rec.maternalGrandparentFamilyName})' : ''}',
                              color: AppColors.rose,
                            ),
                        ],
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_left_rounded,
                      size: 18,
                      color: AppColors.inkMuted(isDark),
                    ),
                    onTap: () => widget.onOpenMember(rec.grandchild.id),
                  ),
                ],
            ],
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ============================================================
        // 5. إحصائية الأسماء المتشابهة (Similar / Repeated Names)
        // ============================================================
        _SectionHeading(
          title: 'إحصائية الأسماء المتشابهة',
          trailing: stats.similarNameGroups.isEmpty
              ? '0'
              : '${stats.similarNameGroups.length} أسماء · ${stats.totalRepeatedNameMembers} فرد',
        ),
        const SizedBox(height: AppSpacing.sm),
        _BorderedMaterialCard(
          children: [
            if (stats.similarNameGroups.isEmpty)
              Padding(
                padding: AppSpacing.card,
                child: Text(
                  'لا توجد أسماء متشابهة أو متكررة داخل هذه العائلة حالياً.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted(isDark),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              )
            else
              for (var i = 0; i < stats.similarNameGroups.length; i++) ...[
                if (i > 0) Divider(height: 1, color: AppColors.border(isDark)),
                _buildSimilarNameGroupTile(
                  stats.similarNameGroups[i],
                  controller,
                  isDark,
                  brand,
                ),
              ],
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // ============================================================
        // 6. إحصائية الأزواج من نفس العائلة (Intra-Family Marriages)
        // ============================================================
        _SectionHeading(
          title: 'إحصائية الأزواج من نفس العائلة',
          trailing: '${stats.intraFamilyMarriagesCount} حالة',
        ),
        const SizedBox(height: AppSpacing.sm),
        _BorderedMaterialCard(
          children: [
            IntrinsicHeight(
              child: Row(
                children: [
                  _MetricCell(
                    label: 'حالات من نفس العائلة ($intraPercent%)',
                    value: '${stats.intraFamilyMarriagesCount}',
                    valueColor: brand,
                  ),
                  VerticalDivider(width: 1, color: AppColors.border(isDark)),
                  _MetricCell(
                    label: 'من خارج العائلة (غير محسوبين)',
                    value: '${stats.externalMarriagesCount}',
                  ),
                ],
              ),
            ),
            if (stats.intraFamilyMarriageRecords.isEmpty) ...[
              Divider(height: 1, color: AppColors.border(isDark)),
              Padding(
                padding: AppSpacing.card,
                child: Text(
                  'لا يوجد أزواج مرتبطون من نفس العائلة بعد. يمكنك ربط زوجين من داخل بطاقة أي فرد لعرض إحصائياتهم وصلة القرابة هنا.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted(isDark),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ] else ...[
              Divider(height: 1, color: AppColors.border(isDark)),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الأفراد المرتبطون: ${stats.intraFamilyUniqueMembersCount} (${stats.intraFamilyHusbandsCount} ذكور · ${stats.intraFamilyWivesCount} إناث)',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.ink(isDark),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'إجمالي ذريتهم: ${stats.intraFamilySonsCount} أبناء (ذكور) · ${stats.intraFamilyDaughtersCount} بنات (إناث)',
                      style: AppTypography.micro.copyWith(
                        color: AppColors.inkMuted(isDark),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              for (final rec in stats.intraFamilyMarriageRecords) ...[
                Divider(height: 1, color: AppColors.border(isDark)),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  title: Text(
                    (rec.memberA.gender == Gender.male &&
                            rec.memberB.gender == Gender.female)
                        ? 'الزوج: ${rec.memberA.displayNameWithTitle}  ⇄  الزوجة: ${rec.memberB.displayNameWithTitle}'
                        : '${rec.memberA.displayNameWithTitle}  ⇄  ${rec.memberB.displayNameWithTitle}',
                    style: AppTypography.body.copyWith(
                      color: AppColors.ink(isDark),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (rec.kinshipTitle != null)
                          _TagBadge(
                            label: 'القرابة: ${rec.kinshipTitle}',
                            color: AppColors.brass,
                          ),
                        _TagBadge(
                          label: 'الأبناء (ذكور): ${rec.sonsCount}',
                          color: brand,
                        ),
                        _TagBadge(
                          label: 'البنات (إناث): ${rec.daughtersCount}',
                          color: AppColors.rose,
                        ),
                      ],
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_left_rounded,
                    size: 18,
                    color: AppColors.inkMuted(isDark),
                  ),
                  onTap: () => widget.onOpenMember(rec.memberA.id),
                ),
              ],
            ],
          ],
        ),

        if (branches.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const _SectionHeading(title: 'الفروع المميزة'),
          const SizedBox(height: AppSpacing.sm),
          _BorderedMaterialCard(
            children: [
              for (var i = 0; i < branches.length; i++) ...[
                if (i > 0) Divider(height: 1, color: AppColors.border(isDark)),
                InkWell(
                  onTap: () => widget.onJumpToBranch(branches[i].anchorId),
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
        ],

        const SizedBox(height: AppSpacing.xl),

        // Backup & Restore
        const _SectionHeading(title: 'النسخ الاحتياطي'),
        const SizedBox(height: AppSpacing.sm),
        _BorderedMaterialCard(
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
              onTap: widget.onImportBackup,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildParentChildrenTile(
    ParentChildrenStats pStats,
    bool isDark,
    Color brand,
  ) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      title: Text(
        pStats.parent.displayNameWithTitle,
        style: AppTypography.body.copyWith(color: AppColors.ink(isDark)),
      ),
      subtitle: Text(
        '${pStats.sonsCount} أبناء · ${pStats.daughtersCount} بنات',
        style: AppTypography.caption.copyWith(
          color: AppColors.inkMuted(isDark),
          fontWeight: FontWeight.w400,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TagBadge(label: '${pStats.total}', color: brand),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            Icons.chevron_left_rounded,
            size: 18,
            color: AppColors.inkMuted(isDark),
          ),
        ],
      ),
      onTap: () => widget.onOpenMember(pStats.parent.id),
    );
  }

  Widget _buildSimilarNameGroupTile(
    SimilarNameGroup group,
    FamilyTreeController controller,
    bool isDark,
    Color brand,
  ) {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      title: Row(
        children: [
          Expanded(
            child: Text(
              group.displayName,
              style: AppTypography.body.copyWith(
                color: AppColors.ink(isDark),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _TagBadge(label: '${group.count} أفراد', color: brand),
        ],
      ),
      children: [
        for (final m in group.members) ...[
          Divider(height: 1, color: AppColors.border(isDark)),
          Builder(
            builder: (_) {
              final meta = controller.intel.metaById[m.id];
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                title: Text(
                  meta?.fullPaternalLineage ?? m.displayNameWithTitle,
                  style: AppTypography.body.copyWith(
                    color: AppColors.ink(isDark),
                  ),
                ),
                subtitle: Text(
                  'الجيل ${meta?.generation ?? 1} · ${meta?.activeBranchName ?? ''}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkMuted(isDark),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_left_rounded,
                  size: 18,
                  color: AppColors.inkMuted(isDark),
                ),
                onTap: () => widget.onOpenMember(m.id),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTypography.caption.copyWith(
            color: AppColors.inkMuted(isDark),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: AppTypography.caption.copyWith(
              color: AppColors.inkMuted(isDark),
            ),
          ),
      ],
    );
  }
}

class _BorderedMaterialCard extends StatelessWidget {
  const _BorderedMaterialCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _TagBadge extends StatelessWidget {
  const _TagBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        label,
        style: AppTypography.micro.copyWith(color: color),
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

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
                color: valueColor ?? AppColors.ink(isDark),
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
