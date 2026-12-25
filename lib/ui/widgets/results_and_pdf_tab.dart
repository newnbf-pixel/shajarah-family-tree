import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/family_tree_controller.dart';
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

    if (!controller.hasActiveFamily) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.picture_as_pdf_rounded,
                size: 52,
                color: Colors.grey,
              ),
              const SizedBox(height: 14),
              const Text(
                'لا توجد نتائج للعرض بعد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'أنشئ عائلة أولاً لعرض الإحصائيات وتصدير الشجرة بصيغة PDF.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onCreateFamily,
                icon: const Icon(Icons.add_rounded),
                label: const Text('إنشاء عائلة جديدة'),
              ),
            ],
          ),
        ),
      );
    }

    final stats = controller.intel.computeStatistics();
    final branches = controller.intel.branches;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        // Hero Print / PDF Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F3D3E), Color(0xFF115E59)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.document.familyName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'تقرير PDF يشمل الإحصائيات + الرسم الشجري + سجل الأنساب',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            PdfPreviewScreen(controller: controller),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0F3D3E),
                  ),
                  icon: const Icon(Icons.print_rounded, size: 19),
                  label: const Text('معاينة وطباعة / مشاركة PDF'),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // KPI Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: [
            _MetricCard(
              title: 'الأفراد',
              value: '${stats.totalMembers}',
              icon: Icons.groups_rounded,
              color: const Color(0xFF0D9488),
            ),
            _MetricCard(
              title: 'الأجيال',
              value: '${stats.totalGenerations}',
              icon: Icons.layers_rounded,
              color: const Color(0xFF2563EB),
            ),
            _MetricCard(
              title: 'الفروع المميزة',
              value: '${stats.totalBranches}',
              icon: Icons.account_tree_rounded,
              color: const Color(0xFF7C3AED),
            ),
            _MetricCard(
              title: 'أحياء / متوفون',
              value: '${stats.livingCount} / ${stats.deceasedCount}',
              icon: Icons.favorite_rounded,
              color: const Color(0xFFC28E2C),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Quick tools
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenKinship,
                icon: const Icon(Icons.hub_rounded, size: 18),
                label: const Text('حاسبة القرابة'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenBranchManager,
                icon: const Icon(Icons.palette_outlined, size: 18),
                label: const Text('إدارة الفروع'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),

        if (branches.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'نتائج الفروع المميزة',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                  const SizedBox(height: 10),
                  for (final b in branches)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: b.color.withValues(alpha: 0.16),
                        child: Text(
                          b.lineageCode,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: b.color,
                          ),
                        ),
                      ),
                      title: Text(
                        b.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${b.memberCount} فرد • عمق ${b.maxDepth} أجيال',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => onJumpToBranch(b.anchorId),
                    ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 12),

        // Generations breakdown
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'التوزيع عبر الأجيال',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
                const SizedBox(height: 10),
                for (final entry in stats.membersByGeneration.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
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
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: stats.totalMembers == 0
                                  ? 0
                                  : entry.value / stats.totalMembers,
                              minHeight: 10,
                              color: const Color(0xFF0D9488),
                              backgroundColor:
                                  Colors.grey.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${entry.value}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Backup & Restore Card
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.copy_all_rounded),
                title: const Text('نسخ احتياطي لهذه العائلة (JSON)'),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: controller.exportJsonPretty()),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم نسخ النسخة الاحتياطية للحافظة بنجاح.'),
                      ),
                    );
                  }
                },
              ),
              Divider(
                height: 1,
                color: (isDark ? Colors.white : Colors.black)
                    .withValues(alpha: 0.06),
              ),
              ListTile(
                leading: const Icon(Icons.download_rounded),
                title: const Text('استيراد عائلة من نسخة احتياطية (JSON)'),
                onTap: onImportBackup,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 19),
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
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
