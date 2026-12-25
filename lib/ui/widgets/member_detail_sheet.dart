import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

class MemberDetailSheet extends StatelessWidget {
  const MemberDetailSheet({
    super.key,
    required this.controller,
    required this.memberId,
    required this.onAddChild,
    required this.onEditMember,
    required this.onPromoteNewRoot,
    required this.onCompareKinship,
    required this.onJumpToMember,
  });

  final FamilyTreeController controller;
  final String memberId;
  final VoidCallback onAddChild;
  final VoidCallback onEditMember;
  final VoidCallback onPromoteNewRoot;
  final VoidCallback onCompareKinship;
  final ValueChanged<String> onJumpToMember;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final member = controller.intel.memberById[memberId];
        final meta = controller.intel.metaById[memberId];
        if (member == null || meta == null) {
          return const SizedBox(height: 120);
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = controller.intel.resolveNodeColor(
          memberId,
          controller.colorMode,
          isDark: isDark,
        );
        final parent = member.parentId != null
            ? controller.intel.memberById[member.parentId!]
            : null;
        final children =
            controller.intel.childrenByParentId[memberId] ?? const [];
        final isRoot = memberId == controller.document.rootId;
        final isBranchFocused = controller.focusedBranchAnchorId == memberId;

        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) {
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
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                      children: [
                        // Header identity card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accent.withValues(alpha: isDark ? 0.30 : 0.14),
                                accent.withValues(alpha: isDark ? 0.12 : 0.04),
                              ],
                              begin: AlignmentDirectional.topStart,
                              end: AlignmentDirectional.bottomEnd,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 26,
                                    backgroundColor: accent,
                                    child: Icon(
                                      isRoot
                                          ? Icons.workspace_premium_rounded
                                          : (member.gender == Gender.female
                                              ? Icons.person_2_rounded
                                              : Icons.person_rounded),
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          member.displayNameWithTitle,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          meta.fullPaternalLineage,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: isDark
                                                ? Colors.white70
                                                : Colors.black54,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    onPressed: onEditMember,
                                    tooltip: 'تعديل البيانات',
                                    icon: const Icon(Icons.edit_rounded, size: 20),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _InfoChip(
                                    icon: Icons.tag_rounded,
                                    label: 'الرمز النسبي: ${meta.lineageCode}',
                                    color: accent,
                                  ),
                                  _InfoChip(
                                    icon: Icons.layers_rounded,
                                    label: 'الجيل ${meta.generation}',
                                    color: accent,
                                  ),
                                  _InfoChip(
                                    icon: Icons.account_tree_rounded,
                                    label: meta.activeBranchName,
                                    color: accent,
                                  ),
                                  if (member.lifespanText.isNotEmpty)
                                    _InfoChip(
                                      icon: Icons.calendar_today_rounded,
                                      label: member.lifespanText,
                                      color: member.isDeceased
                                          ? const Color(0xFFB45309)
                                          : accent,
                                    ),
                                  if (member.city != null &&
                                      member.city!.isNotEmpty)
                                    _InfoChip(
                                      icon: Icons.location_on_rounded,
                                      label: member.city!,
                                      color: accent,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Quick Action Grid
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: onAddChild,
                              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                              label: const Text('إضافة ابن / ابنة'),
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _showAddSpouseDialog(context, member),
                              icon: const Icon(Icons.favorite_border_rounded, size: 18),
                              label: const Text('إضافة زوج/ة'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                controller.focusBranch(memberId);
                                Navigator.pop(context);
                              },
                              icon: Icon(
                                isBranchFocused
                                    ? Icons.visibility_rounded
                                    : Icons.center_focus_strong_rounded,
                                size: 18,
                              ),
                              label: Text(
                                isBranchFocused
                                    ? 'إظهار الشجرة كاملة'
                                    : 'التركيز على الفرع',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: onCompareKinship,
                              icon: const Icon(Icons.hub_rounded, size: 18),
                              label: const Text('حساب صلة القرابة'),
                            ),
                            if (isRoot)
                              OutlinedButton.icon(
                                onPressed: onPromoteNewRoot,
                                icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                                label: const Text('إضافة أب أعلى (توسع للأعلى)'),
                              ),
                          ],
                        ),

                        if (member.notes != null &&
                            member.notes!.trim().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _SectionHeader(title: 'نبذة وسيرة مختصرة', icon: Icons.notes_rounded),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1D2D32)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              member.notes!,
                              style: const TextStyle(height: 1.5, fontSize: 13.5),
                            ),
                          ),
                        ],

                        if (member.phone != null &&
                            member.phone!.trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          ListTile(
                            dense: true,
                            tileColor:
                                isDark ? const Color(0xFF1D2D32) : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: Icon(Icons.phone_rounded, color: accent),
                            title: Text(member.phone!),
                            subtitle: const Text('رقم التواصل'),
                          ),
                        ],

                        // Parent card
                        if (parent != null) ...[
                          const SizedBox(height: 16),
                          const _SectionHeader(
                            title: 'الوالد في الشجرة',
                            icon: Icons.north_rounded,
                          ),
                          const SizedBox(height: 6),
                          ListTile(
                            tileColor:
                                isDark ? const Color(0xFF1D2D32) : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: CircleAvatar(
                              backgroundColor: accent.withValues(alpha: 0.16),
                              child: Icon(Icons.person_rounded, color: accent),
                            ),
                            title: Text(
                              parent.displayNameWithTitle,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            trailing: const Icon(Icons.chevron_left_rounded),
                            onTap: () {
                              Navigator.pop(context);
                              onJumpToMember(parent.id);
                            },
                          ),
                        ],

                        // Spouses Section
                        const SizedBox(height: 16),
                        _SectionHeader(
                          title: 'الأزواج / الزوجات (${member.spouses.length})',
                          icon: Icons.favorite_rounded,
                        ),
                        const SizedBox(height: 6),
                        if (member.spouses.isEmpty)
                          Text(
                            'لم تتم إضافة زوج أو زوجة بعد.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          )
                        else
                          ...member.spouses.map(
                            (sp) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: ListTile(
                                dense: true,
                                tileColor: isDark
                                    ? const Color(0xFF1D2D32)
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                leading: Icon(
                                  Icons.favorite_rounded,
                                  color: Colors.pink.shade400,
                                  size: 20,
                                ),
                                title: Text(
                                  sp.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: sp.notes != null
                                    ? Text(sp.notes!)
                                    : null,
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                  ),
                                  onPressed: () => controller.removeSpouse(
                                    memberId: memberId,
                                    spouseId: sp.id,
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Direct Children Section
                        const SizedBox(height: 16),
                        _SectionHeader(
                          title:
                              'الأبناء المباشرون (${children.length}) • إجمالي الذرية (${meta.totalDescendantsCount})',
                          icon: Icons.groups_rounded,
                        ),
                        const SizedBox(height: 6),
                        if (children.isEmpty)
                          Text(
                            'لا يوجد أبناء مضافون حالياً — اضغط "إضافة ابن / ابنة" لتوسيع هذا الفرع.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          )
                        else
                          ...children.map((kid) {
                            final kidMeta = controller.intel.metaById[kid.id];
                            final kidColor = controller.intel.resolveNodeColor(
                              kid.id,
                              controller.colorMode,
                              isDark: isDark,
                            );
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: ListTile(
                                tileColor: isDark
                                    ? const Color(0xFF1D2D32)
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: kidColor.withValues(alpha: 0.25),
                                  ),
                                ),
                                leading: CircleAvatar(
                                  backgroundColor:
                                      kidColor.withValues(alpha: 0.16),
                                  child: Text(
                                    kidMeta?.lineageCode ?? '',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: kidColor,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  kid.displayNameWithTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${kid.gender.childLabel}${kidMeta != null && kidMeta.totalDescendantsCount > 0 ? ' • الذرية: ${kidMeta.totalDescendantsCount}' : ''}',
                                ),
                                trailing: const Icon(Icons.chevron_left_rounded),
                                onTap: () {
                                  Navigator.pop(context);
                                  onJumpToMember(kid.id);
                                },
                              ),
                            );
                          }),

                        // Delete action (disabled for root)
                        if (!isRoot) ...[
                          const SizedBox(height: 22),
                          TextButton.icon(
                            onPressed: () =>
                                _confirmDelete(context, member, meta),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red.shade600,
                            ),
                            icon: const Icon(Icons.delete_forever_rounded),
                            label: Text(
                              meta.totalDescendantsCount > 0
                                  ? 'حذف هذا الفرد وفرعه (${meta.totalDescendantsCount + 1} فرد)'
                                  : 'حذف هذا الفرد من الشجرة',
                            ),
                          ),
                        ],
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

  Future<void> _showAddSpouseDialog(
    BuildContext context,
    FamilyMember member,
  ) async {
    final nameCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          member.gender == Gender.male ? 'إضافة زوجة' : 'إضافة زوج',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل',
                hintText: 'مثال: نورة بنت سعد',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظات (اختياري)',
                hintText: 'مثال: رحمها الله أو العائلة',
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
            child: const Text('إضافة'),
          ),
        ],
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty) {
      controller.addSpouse(
        memberId: member.id,
        spouseName: nameCtrl.text,
        notes: notesCtrl.text,
      );
    }
    nameCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FamilyMember member,
    MemberComputedMeta meta,
  ) async {
    final total = meta.totalDescendantsCount + 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text(
          meta.totalDescendantsCount > 0
              ? 'سيتم حذف "${member.displayNameWithTitle}" وجميع ذريته ($total فرد). هل أنت متأكد؟'
              : 'هل تريد حذف "${member.displayNameWithTitle}" من شجرة العائلة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، حذف'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      controller.deleteMemberSubtree(member.id);
      Navigator.pop(context);
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.black.withValues(alpha: 0.28)
            : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
