import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../pdf_preview_screen.dart';

class StatsAndBackupSheet extends StatelessWidget {
  const StatsAndBackupSheet({
    super.key,
    required this.controller,
  });

  final FamilyTreeController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final stats = controller.intel.computeStatistics();
        final branches = controller.intel.branches;

        return DraggableScrollableSheet(
          initialChildSize: 0.80,
          minChildSize: 0.50,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollCtrl) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF152226) : const Color(0xFFFAF8F3),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.insights_rounded,
                          color: Color(0xFFC6933A),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'الإحصائيات وإدارة الشجرة',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 32),
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PdfPreviewScreen(
                                  controller: controller,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                          label: const Text(
                            'إظهار التقرير الكامل وطباعته PDF',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFB91C1C),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Summary metric grid
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 2.15,
                          children: [
                            _StatCard(
                              label: 'إجمالي الأفراد',
                              value: '${stats.totalMembers}',
                              icon: Icons.groups_rounded,
                              color: const Color(0xFF0F766E),
                            ),
                            _StatCard(
                              label: 'عدد الأجيال',
                              value: '${stats.totalGenerations}',
                              icon: Icons.layers_rounded,
                              color: const Color(0xFF1D4ED8),
                            ),
                            _StatCard(
                              label: 'الفروع المميزة',
                              value: '${stats.totalBranches}',
                              icon: Icons.account_tree_rounded,
                              color: const Color(0xFF9333EA),
                            ),
                            _StatCard(
                              label: 'الأحياء / المتوفون',
                              value:
                                  '${stats.livingCount} / ${stats.deceasedCount}',
                              icon: Icons.favorite_rounded,
                              color: const Color(0xFFC08A28),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Gender breakdown bar
                        _CardSection(
                          title: 'التوزيع حسب النوع',
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'ذكور: ${stats.maleCount}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ),
                                  Text(
                                    'إناث: ${stats.femaleCount}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF9D174D),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  height: 12,
                                  child: Row(
                                    children: [
                                      if (stats.maleCount > 0)
                                        Expanded(
                                          flex: stats.maleCount,
                                          child: Container(
                                            color: const Color(0xFF0F766E),
                                          ),
                                        ),
                                      if (stats.femaleCount > 0)
                                        Expanded(
                                          flex: stats.femaleCount,
                                          child: Container(
                                            color: const Color(0xFF9D174D),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Generations chart
                        _CardSection(
                          title: 'توزيع الأفراد عبر الأجيال',
                          child: Column(
                            children: [
                              for (final entry
                                  in stats.membersByGeneration.entries)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 68,
                                        child: Text(
                                          'الجيل ${entry.key}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: stats.totalMembers == 0
                                                ? 0
                                                : entry.value /
                                                    stats.totalMembers,
                                            minHeight: 11,
                                            color: const Color(0xFF0F766E),
                                            backgroundColor: Colors.grey
                                                .withValues(alpha: 0.16),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        width: 28,
                                        child: Text(
                                          '${entry.value}',
                                          textAlign: TextAlign.end,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),

                        if (branches.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _CardSection(
                            title: 'حجم الفروع المميزة',
                            child: Column(
                              children: [
                                for (final b in branches)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: b.color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 112,
                                          child: Text(
                                            b.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: stats.totalMembers == 0
                                                  ? 0
                                                  : b.memberCount /
                                                      stats.totalMembers,
                                              minHeight: 10,
                                              color: b.color,
                                              backgroundColor: Colors.grey
                                                  .withValues(alpha: 0.16),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${b.memberCount}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),

                        // Family Tree Management & Backup Actions
                        _CardSection(
                          title: 'إدارة الشجرة والنسخ الاحتياطي',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.edit_note_rounded),
                                title: const Text('تعديل اسم شجرة العائلة'),
                                subtitle: Text(controller.document.familyName),
                                onTap: () => _editFamilyNameDialog(context),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.copy_all_rounded),
                                title: const Text(
                                  'تصدير نسخة احتياطية (نسخ JSON)',
                                ),
                                subtitle: const Text(
                                  'لحفظ بيانات الشجرة أو نقلها لجهاز آخر',
                                ),
                                onTap: () async {
                                  final data = controller.exportJsonPretty();
                                  await Clipboard.setData(
                                    ClipboardData(text: data),
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'تم نسخ بيانات الشجرة (JSON) إلى الحافظة بنجاح.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                              const Divider(height: 1),
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.download_rounded),
                                title: const Text(
                                  'استيراد نسخة احتياطية (لصق JSON)',
                                ),
                                onTap: () => _importJsonDialog(context),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: Color(0xFF0F766E),
                                ),
                                title: const Text('بدء شجرة عائلية جديدة خاصة بك'),
                                subtitle: const Text(
                                  'إنشاء شجرة نظيفة تبدأ بالجد المؤسس الذي تحدده',
                                ),
                                onTap: () => _startFreshTreeDialog(context),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.restore_rounded),
                                title: const Text(
                                  'تحميل النموذج التفاعلي (شجرة آل المنصور)',
                                ),
                                onTap: () {
                                  controller.loadSampleTree();
                                  Navigator.pop(context);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _editFamilyNameDialog(BuildContext context) async {
    final nameCtrl =
        TextEditingController(text: controller.document.familyName);
    final subCtrl =
        TextEditingController(text: controller.document.subtitle ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل اسم الشجرة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم العائلة / الشجرة'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: subCtrl,
              decoration: const InputDecoration(labelText: 'وصف مختصر (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    if (ok == true) {
      controller.updateFamilyMeta(
        familyName: nameCtrl.text,
        subtitle: subCtrl.text,
      );
    }
    nameCtrl.dispose();
    subCtrl.dispose();
  }

  Future<void> _startFreshTreeDialog(BuildContext context) async {
    final familyCtrl = TextEditingController();
    final rootNameCtrl = TextEditingController();
    final rootTitleCtrl = TextEditingController(text: 'الشيخ');
    final birthCtrl = TextEditingController();
    var gender = Gender.male;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('إنشاء شجرة عائلية جديدة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: familyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم العائلة',
                    hintText: 'مثال: شجرة آل فلان',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rootNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الجد المؤسس *',
                    hintText: 'مثال: إبراهيم',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rootTitleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اللقب (اختياري)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: birthCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'سنة الميلاد (اختياري)',
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<Gender>(
                  segments: const [
                    ButtonSegment(value: Gender.male, label: Text('ذكر')),
                    ButtonSegment(value: Gender.female, label: Text('أنثى')),
                  ],
                  selected: {gender},
                  onSelectionChanged: (s) => setState(() => gender = s.first),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إنشاء الشجرة'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && rootNameCtrl.text.trim().isNotEmpty) {
      controller.startFreshTree(
        familyName: familyCtrl.text.trim().isEmpty
            ? 'شجرة ${rootNameCtrl.text.trim()}'
            : familyCtrl.text.trim(),
        rootName: rootNameCtrl.text,
        rootTitle: rootTitleCtrl.text,
        rootGender: gender,
        rootBirthYear: int.tryParse(birthCtrl.text.trim()),
      );
      if (context.mounted) Navigator.pop(context);
    }

    familyCtrl.dispose();
    rootNameCtrl.dispose();
    rootTitleCtrl.dispose();
    birthCtrl.dispose();
  }

  Future<void> _importJsonDialog(BuildContext context) async {
    final jsonCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استيراد نسخة احتياطية (JSON)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: jsonCtrl,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'الصق نص JSON هنا...',
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () async {
                  final clip = await Clipboard.getData(Clipboard.kTextPlain);
                  if (clip?.text != null) {
                    jsonCtrl.text = clip!.text!;
                  }
                },
                icon: const Icon(Icons.paste_rounded, size: 18),
                label: const Text('لصق من الحافظة'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('استيراد'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      final err = controller.importJson(jsonCtrl.text);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'تم استيراد شجرة العائلة بنجاح!'),
        ),
      );
      if (err == null) Navigator.pop(context);
    }

    jsonCtrl.dispose();
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1D2D32) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardSection extends StatelessWidget {
  const _CardSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1D2D32) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
