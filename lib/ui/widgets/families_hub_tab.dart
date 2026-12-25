import 'package:material_ui/material_ui.dart';

import '../../engine/branch_intelligence.dart';
import '../../engine/family_linker_engine.dart';
import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

class FamiliesHubTab extends StatelessWidget {
  const FamiliesHubTab({
    super.key,
    required this.controller,
    required this.onCreateFamily,
    required this.onOpenFamilyTree,
    required this.onLinkFamilies,
    required this.onLinkByMother,
    required this.onImportBackup,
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final families = controller.families;

    // Clean, calm empty state on first launch (NO fake preloaded data!)
    if (families.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_tree_rounded,
                  size: 44,
                  color: Color(0xFF0D9488),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'ابدأ ببناء شجرة عائلتك',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'أنشئ عائلة جديدة ووسّعها تدريجياً لتتحول إلى شجرة كاملة، أو أنشئ عدة عوائل واربطها عند تشابه الجذر أو عبر أم واحدة جامعة (إخوة لأم).',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onCreateFamily,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('إنشاء عائلة جديدة'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onImportBackup,
                  icon: const Icon(Icons.download_rounded, size: 19),
                  label: const Text('استيراد نسخة احتياطية (JSON)'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final rootMatches = controller.rootMatchGroups;
    final motherMatches = controller.sharedMotherMatchGroups;
    final crossMatches = controller.crossFamilyMatches;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        // Top action row
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onCreateFamily,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text('عائلة جديدة'),
              ),
            ),
            if (families.length >= 2) ...[
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => onLinkFamilies(),
                  icon: const Icon(Icons.link_rounded, size: 19),
                  label: const Text('ربط عوائل'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),

        // Dedicated 1-tap shortcut for linking families via ONE Mother (إخوة لأم)!
        if (families.length >= 2) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () => onLinkByMother(),
              style: FilledButton.styleFrom(
                backgroundColor:
                    Colors.pink.shade400.withValues(alpha: isDark ? 0.22 : 0.11),
                foregroundColor:
                    isDark ? Colors.pink.shade200 : Colors.pink.shade700,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.favorite_rounded, size: 18),
              label: const Text(
                'ربط عوائل بأم واحدة (إخوة لأم)',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],

        // Smart Shared-Mother Match Banner(s) — Maternal Half-Siblings (إخوة لأم)!
        for (final mGroup in motherMatches) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.pink.shade400.withValues(alpha: isDark ? 0.24 : 0.11),
                  const Color(0xFFC28E2C)
                      .withValues(alpha: isDark ? 0.16 : 0.07),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.pink.shade400.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      color: Colors.pink.shade400,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'أم مشتركة «${mGroup.displayMotherName}» (إخوة لأم)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'تشترك ${mGroup.familyIds.length} عوائل (${mGroup.familyIds.map((id) => controller.familyById(id)?.familyName ?? '').join('، ')}) في أم واحدة. اضغط للربط المباشر بضغطة واحدة.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.pink.shade400,
                    ),
                    onPressed: () => onLinkByMother(
                      preselectedFamilyIds: mGroup.familyIds,
                      initialMotherName: mGroup.displayMotherName,
                    ),
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: const Text('ربط سريع بالأم الآن'),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Smart Root-Name Match Suggestion Banner(s)
        for (final group in rootMatches) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0D9488).withValues(alpha: isDark ? 0.25 : 0.12),
                  const Color(0xFFC28E2C).withValues(alpha: isDark ? 0.16 : 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF0D9488).withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: Color(0xFF0D9488),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تشابه في اسم الجذر «${group.displayRootName}»',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'تم العثور على ${group.familyIds.length} عوائل تشترك في نفس الجذر (${group.familyIds.map((id) => controller.familyById(id)?.familyName ?? '').join('، ')}). يمكنك دمجها في شجرة واحدة موحدة بضغطة زر.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: isDark ? Colors.white70 : const Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.tonalIcon(
                    onPressed: () => onLinkFamilies(
                      initialFamilyIds: group.familyIds,
                      strategy: FamilyMergeStrategy.unifySameRoot,
                    ),
                    icon: const Icon(Icons.merge_type_rounded, size: 18),
                    label: const Text('ربطها في شجرة موحدة'),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Cross-Family Ancestor Link Suggestions (Root of Family B matches member in Family A)
        for (final match in crossMatches.take(2)) ...[
          const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final src = controller.familyById(match.sourceFamilyId);
              final dst = controller.familyById(match.targetFamilyId);
              if (src == null || dst == null) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF161B22) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFC28E2C).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.subdirectory_arrow_left_rounded,
                      color: Color(0xFFC28E2C),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'جذر «${src.familyName}» يطابق «${match.matchedName}» داخل «${dst.familyName}»',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onLinkFamilies(
                        initialFamilyIds: [dst.id, src.id],
                        strategy: FamilyMergeStrategy.attachUnderMember,
                        targetMemberId: match.targetMemberId,
                      ),
                      child: const Text('ربط'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        const SizedBox(height: 16),
        Text(
          'العوائل المحفوظة (${families.length})',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white70 : const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 10),

        for (final fam in families)
          _FamilyCard(
            family: fam,
            isActive: controller.document.id == fam.id,
            onOpen: () => onOpenFamilyTree(fam.id),
            onLinkByMother: families.length >= 2
                ? () => onLinkByMother(preselectedFamilyIds: [fam.id])
                : null,
            onDelete: () => _confirmDeleteFamily(context, fam),
          ),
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
        title: const Text('حذف العائلة'),
        content: Text(
          'هل تريد حذف «${fam.familyName}» (${fam.members.length} فرد) نهائياً؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isDark ? const Color(0xFF161B22) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isActive
                    ? const Color(0xFF0D9488)
                    : (isDark
                        ? const Color(0xFF262D36)
                        : const Color(0xFFE5EAF0)),
                width: isActive ? 1.8 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488)
                            .withValues(alpha: isDark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.account_tree_rounded,
                        color: Color(0xFF0D9488),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (isActive) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0D9488)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'مفتوحة',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0D9488),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'الجذر: $rootName',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onLinkByMother != null)
                      IconButton(
                        tooltip: 'ربط هذه العائلة بأخرى عبر أم واحدة',
                        onPressed: onLinkByMother,
                        icon: Icon(
                          Icons.favorite_border_rounded,
                          color: Colors.pink.shade400,
                          size: 20,
                        ),
                      ),
                    IconButton(
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.grey.shade500,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _MiniPill(label: '${stats.totalMembers} فرد'),
                    _MiniPill(label: '${stats.totalGenerations} أجيال'),
                    _MiniPill(label: '${stats.totalBranches} فروع'),
                    if (family.linkedSourceNames.isNotEmpty)
                      _MiniPill(
                        label: 'مرتبطة (${family.linkedSourceNames.length})',
                        accent: const Color(0xFF0D9488),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, this.accent});

  final String label;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = accent ?? (isDark ? Colors.white70 : const Color(0xFF475569));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent != null
            ? accent!.withValues(alpha: 0.12)
            : (isDark ? const Color(0xFF21262D) : const Color(0xFFF1F5F9)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: c,
        ),
      ),
    );
  }
}
