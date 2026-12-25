import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import 'add_spouse_sheet.dart';
import 'link_by_mother_sheet.dart';
import 'member_editor_sheet.dart';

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
    required this.onJumpToCrossFamilyMember,
  });

  final FamilyTreeController controller;
  final String memberId;
  final VoidCallback onAddChild;
  final VoidCallback onEditMember;
  final VoidCallback onPromoteNewRoot;
  final VoidCallback onCompareKinship;
  final ValueChanged<String> onJumpToMember;
  final void Function(String familyId, String memberId)
      onJumpToCrossFamilyMember;

  void _jumpToTarget(
    BuildContext context, {
    required String memberId,
    String? familyId,
  }) {
    Navigator.pop(context);
    if (familyId != null && familyId != controller.document.id) {
      onJumpToCrossFamilyMember(familyId, memberId);
    } else {
      onJumpToMember(memberId);
    }
  }

  Future<void> _pickMotherFromFamilies(
    BuildContext context,
    FamilyMember member,
  ) async {
    final picked = await showModalBottomSheet<CrossFamilyMemberRef>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PickMemberFromFamiliesSheet(
        controller: controller,
        title: 'تحديد أم «${member.name}» من العوائل',
        subtitle:
            'اختر الأم من أي عائلة محفوظة — وسيتم ربطها بالأب تلقائياً',
        preferGender: Gender.female,
        excludeFamilyId: controller.document.id,
        excludeMemberId: member.id,
      ),
    );
    if (picked == null || !context.mounted) return;
    final err = controller.assignChildMotherFromFamily(
      childId: member.id,
      motherFamilyId: picked.familyId,
      motherMemberId: picked.member.id,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ??
              'تم تحديد «${picked.member.displayNameWithTitle}» (${picked.familyName}) كأم لـ «${member.name}».',
        ),
      ),
    );
  }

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
        final otherParentChildren =
            controller.intel.childrenWhereMemberIsOtherParent(memberId);
        final crossFamilyKids = controller.crossFamilyChildrenOf(
          controller.document.id,
          memberId,
        );
        final isRoot = memberId == controller.document.rootId;
        final isBranchFocused = controller.focusedBranchAnchorId == memberId;
        final hasMultipleSpouses = member.spouses.length > 1;

        return DraggableScrollableSheet(
          initialChildSize: 0.76,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF181D1B) : const Color(0xFFF5F6F3),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.35),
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
                            color: isDark ? const Color(0xFF1F2522) : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.35),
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
                                    child: Text(
                                      member.name.isNotEmpty
                                          ? member.name.characters.first
                                          : '؟',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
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
                                            fontSize: 19,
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
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  _InfoChip(
                                    icon: Icons.tag_rounded,
                                    label: 'الرمز: ${meta.lineageCode}',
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
                                  if (meta.motherName != null &&
                                      meta.motherName!.isNotEmpty)
                                    GestureDetector(
                                      onTap: meta.motherLinkedMemberId != null
                                          ? () => _jumpToTarget(
                                                context,
                                                memberId:
                                                    meta.motherLinkedMemberId!,
                                                familyId:
                                                    meta.motherLinkedFamilyId,
                                              )
                                          : null,
                                      child: _InfoChip(
                                        icon: Icons.favorite_rounded,
                                        label:
                                            '${meta.secondParentPrefix}: ${meta.motherName}'
                                            '${meta.motherLinkedFamilyName != null ? ' (${meta.motherLinkedFamilyName})' : ''}'
                                            '${meta.motherLinkedMemberId != null ? ' ↗' : ''}',
                                        color: meta.motherBadgeColor ??
                                            const Color(0xFF9F3A56),
                                      ),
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

                        // Quick Actions
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: onAddChild,
                              icon: const Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 18,
                              ),
                              label: const Text('إضافة ابن / ابنة'),
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _openAddSpouseSheet(context),
                              icon: const Icon(
                                Icons.favorite_border_rounded,
                                size: 18,
                              ),
                              label: Text(
                                member.gender == Gender.male
                                    ? 'تحديد / ربط زوجة'
                                    : 'تحديد / ربط زوج',
                              ),
                            ),
                            if (!meta.parentIsFemale)
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _pickMotherFromFamilies(context, member),
                                icon: Icon(
                                  Icons.family_restroom_rounded,
                                  size: 18,
                                  color: const Color(0xFF9F3A56),
                                ),
                                label: Text(
                                  meta.motherName == null
                                      ? 'تحديد الأم من العوائل'
                                      : 'تغيير الأم من العوائل',
                                ),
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
                              label: const Text('حساب القرابة'),
                            ),
                            if (isRoot) ...[
                              OutlinedButton.icon(
                                onPressed: onPromoteNewRoot,
                                icon: const Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 18,
                                ),
                                label: const Text('إضافة أب أعلى'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  showModalBottomSheet<void>(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => AddMaternalHalfSiblingSheet(
                                      controller: controller,
                                    ),
                                  );
                                },
                                icon: Icon(
                                  Icons.favorite_rounded,
                                  size: 17,
                                  color: const Color(0xFF9F3A56),
                                ),
                                label: Text(
                                  member.gender == Gender.female
                                      ? 'إضافة فرع (أخ لأم)'
                                      : 'إضافة أخ/أخت لأم',
                                ),
                              ),
                            ],
                          ],
                        ),

                        if (member.notes != null &&
                            member.notes!.trim().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          const _SectionHeader(
                            title: 'نبذة وملاحظات',
                            icon: Icons.notes_rounded,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1F2522)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              member.notes!,
                              style:
                                  const TextStyle(height: 1.5, fontSize: 13.5),
                            ),
                          ),
                        ],

                        // Parents Section (Father + Mother)
                        if (parent != null || meta.motherName != null) ...[
                          const SizedBox(height: 16),
                          const _SectionHeader(
                            title: 'الوالدان',
                            icon: Icons.north_rounded,
                          ),
                          const SizedBox(height: 6),
                          if (parent != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: ListTile(
                                dense: true,
                                tileColor: isDark
                                    ? const Color(0xFF1F2522)
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                leading: CircleAvatar(
                                  radius: 17,
                                  backgroundColor:
                                      accent.withValues(alpha: 0.16),
                                  child: Icon(
                                    Icons.person_rounded,
                                    color: accent,
                                    size: 18,
                                  ),
                                ),
                                title: Text(
                                  parent.displayNameWithTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  parent.gender == Gender.female
                                      ? (meta.isMaternalHalfBranch
                                          ? 'الأم الجامعة (إخوة لأم)'
                                          : 'الأم')
                                      : 'الأب',
                                ),
                                trailing:
                                    const Icon(Icons.chevron_left_rounded),
                                onTap: () {
                                  Navigator.pop(context);
                                  onJumpToMember(parent.id);
                                },
                              ),
                            ),
                          if (meta.motherName != null)
                            ListTile(
                              dense: true,
                              tileColor: isDark
                                  ? const Color(0xFF1F2522)
                                  : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: (meta.motherBadgeColor ??
                                          const Color(0xFF9F3A56))
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              leading: CircleAvatar(
                                radius: 17,
                                backgroundColor: (meta.motherBadgeColor ??
                                        const Color(0xFF9F3A56))
                                    .withValues(alpha: 0.16),
                                child: Icon(
                                  Icons.favorite_rounded,
                                  color: meta.motherBadgeColor ??
                                      const Color(0xFF9F3A56),
                                  size: 17,
                                ),
                              ),
                              title: Text(
                                meta.motherName!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                meta.motherLinkedMemberId != null
                                    ? (meta.motherLinkedFamilyName != null
                                        ? '${meta.secondParentPrefix} • من ${meta.motherLinkedFamilyName} (اضغط للانتقال)'
                                        : '${meta.secondParentPrefix} • من نفس العائلة (اضغط للانتقال)')
                                    : (meta.isMaternalHalfBranch
                                        ? 'الأب (يُحفظ النسب لأبيه — أخ لأم)'
                                        : meta.secondParentPrefix),
                              ),
                              trailing: meta.motherLinkedMemberId != null
                                  ? const Icon(Icons.open_in_new_rounded, size: 18)
                                  : null,
                              onTap: meta.motherLinkedMemberId != null
                                  ? () => _jumpToTarget(
                                        context,
                                        memberId: meta.motherLinkedMemberId!,
                                        familyId: meta.motherLinkedFamilyId,
                                      )
                                  : null,
                            ),
                        ],

                        // Spouses Section (supports same-family, cross-family & external spouses!)
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _SectionHeader(
                                title: member.gender == Gender.male
                                    ? 'الزوجات (${member.spouses.length})'
                                    : 'الأزواج (${member.spouses.length})',
                                icon: Icons.favorite_rounded,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _openAddSpouseSheet(context),
                              icon: const Icon(Icons.add_rounded, size: 17),
                              label: const Text('تحديد من العوائل'),
                            ),
                          ],
                        ),
                        if (member.spouses.isEmpty)
                          Text(
                            'لم تتم إضافة زوج أو زوجة بعد — يمكنك الاختيار من أي عائلة محفوظة أو إضافة اسم خارجي.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          )
                        else
                          ...member.spouses.map((sp) {
                            final spColor = controller.intel
                                .spouseBadgeColor(memberId, sp.id);
                            final spName =
                                controller.intel.resolveSpouseName(sp);
                            final spouseKids = controller.intel
                                .childrenOfSpouse(memberId, sp.id);
                            final kidsCount = spouseKids.length;
                            final spouseSons = spouseKids
                                .where((k) => k.gender == Gender.male)
                                .length;
                            final spouseDaughters = kidsCount - spouseSons;
                            final badgeText = sp.isCrossFamily
                                ? (sp.linkedFamilyName ?? 'عائلة أخرى')
                                : (sp.isFromSameFamily ? 'من نفس العائلة' : null);
                            final badgeColor = sp.isCrossFamily
                                ? const Color(0xFF2563EB)
                                : const Color(0xFF1B4332);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: ListTile(
                                dense: true,
                                tileColor: isDark
                                    ? const Color(0xFF1F2522)
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                  side: BorderSide(
                                    color: spColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                leading: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: spColor.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    sp.isLinkedToMember
                                        ? Icons.link_rounded
                                        : Icons.favorite_rounded,
                                    color: spColor,
                                    size: 18,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        spName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (badgeText != null) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: badgeColor.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          badgeText,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: badgeColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  [
                                    if (hasMultipleSpouses || kidsCount > 0)
                                      'أبناء (ذكور): $spouseSons • بنات (إناث): $spouseDaughters',
                                    if (sp.notes != null &&
                                        sp.notes!.isNotEmpty)
                                      sp.notes!,
                                  ].join(' • '),
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (sp.linkedMemberId != null)
                                      IconButton(
                                        tooltip: 'الانتقال لملفه في عائلته',
                                        icon: const Icon(
                                          Icons.open_in_new_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () => _jumpToTarget(
                                          context,
                                          memberId: sp.linkedMemberId!,
                                          familyId: sp.linkedFamilyId,
                                        ),
                                      ),
                                    IconButton(
                                      tooltip: 'إزالة',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () => controller.removeSpouse(
                                        memberId: memberId,
                                        spouseId: sp.id,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: sp.linkedMemberId != null
                                    ? () => _jumpToTarget(
                                          context,
                                          memberId: sp.linkedMemberId!,
                                          familyId: sp.linkedFamilyId,
                                        )
                                    : null,
                              ),
                            );
                          }),

                        // Direct Children Section — Grouped clearly by Mother when father has 2+ wives!
                        const SizedBox(height: 16),
                        _SectionHeader(
                          title:
                              'الأبناء المباشرون (${children.length}) • إجمالي الذرية (${meta.totalDescendantsCount})',
                          icon: Icons.groups_rounded,
                        ),
                        const SizedBox(height: 8),
                        if (children.isEmpty)
                          Text(
                            'لا يوجد أبناء مضافون حالياً — اضغط "إضافة ابن / ابنة" لتوسيع هذا الفرع.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          )
                        else if (hasMultipleSpouses) ...[
                          for (final sp in member.spouses) ...[
                            _buildWifeChildrenGroup(
                              context: context,
                              father: member,
                              spouse: sp,
                              kids: controller.intel
                                  .childrenOfSpouse(memberId, sp.id),
                              isDark: isDark,
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (controller.intel
                              .childrenOfSpouse(memberId, null)
                              .isNotEmpty)
                            _buildUnassignedChildrenGroup(
                              context: context,
                              father: member,
                              kids: controller.intel
                                  .childrenOfSpouse(memberId, null),
                              isDark: isDark,
                            ),
                        ] else ...[
                          for (final kid in children)
                            _buildChildTile(
                              context: context,
                              kid: kid,
                              father: member,
                              isDark: isDark,
                              showAssignMotherBtn: false,
                            ),
                        ],

                        // Children where this member is linked as the OTHER parent inside THIS family
                        if (otherParentChildren.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _SectionHeader(
                            title:
                                'أبناء من الزواج داخل العائلة (${otherParentChildren.length})',
                            icon: Icons.family_restroom_rounded,
                          ),
                          const SizedBox(height: 6),
                          for (final kid in otherParentChildren)
                            _buildChildTile(
                              context: context,
                              kid: kid,
                              father: member,
                              isDark: isDark,
                              showAssignMotherBtn: false,
                            ),
                        ],

                        // Children residing in OTHER saved families where this member is their linked Mother / Father!
                        if (crossFamilyKids.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _SectionHeader(
                            title:
                                'الأبناء في العوائل الأخرى (${crossFamilyKids.length})',
                            icon: Icons.public_rounded,
                          ),
                          const SizedBox(height: 6),
                          for (final ref in crossFamilyKids)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: ListTile(
                                dense: true,
                                tileColor: isDark
                                    ? const Color(0xFF1F2522)
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: const Color(0xFF2563EB)
                                        .withValues(alpha: 0.28),
                                  ),
                                ),
                                leading: CircleAvatar(
                                  radius: 17,
                                  backgroundColor: const Color(0xFF2563EB)
                                      .withValues(alpha: 0.14),
                                  child: Text(
                                    ref.member.name.isNotEmpty
                                        ? ref.member.name.characters.first
                                        : '؟',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  ref.member.displayNameWithTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${ref.familyName} • ${ref.fullLineage}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                trailing: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                ),
                                onTap: () => _jumpToTarget(
                                  context,
                                  memberId: ref.member.id,
                                  familyId: ref.familyId,
                                ),
                              ),
                            ),
                        ],

                        // Delete action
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

  Widget _buildWifeChildrenGroup({
    required BuildContext context,
    required FamilyMember father,
    required SpouseInfo spouse,
    required List<FamilyMember> kids,
    required bool isDark,
  }) {
    final spColor = controller.intel.spouseBadgeColor(father.id, spouse.id);
    final spName = controller.intel.resolveSpouseName(spouse);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: spColor.withValues(alpha: isDark ? 0.12 : 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: spColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: spColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${father.gender == Gender.female ? 'أبناء الزوج' : 'أبناء الزوجة'}: $spName (${kids.length})',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: spColor,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => MemberEditorSheet(
                      controller: controller,
                      mode: MemberEditorMode.addChild,
                      targetMemberId: father.id,
                      initialMotherSpouseId: spouse.id,
                    ),
                  );
                },
                icon: Icon(Icons.add_rounded, size: 16, color: spColor),
                label: Text(
                  'إضافة ابن لها',
                  style: TextStyle(fontSize: 11.5, color: spColor),
                ),
              ),
            ],
          ),
          if (kids.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'لم يُنسب أبناء لهذه الزوجة بعد.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark ? Colors.white54 : Colors.black45,
                ),
              ),
            )
          else ...[
            const SizedBox(height: 6),
            for (final kid in kids)
              _buildChildTile(
                context: context,
                kid: kid,
                father: father,
                isDark: isDark,
                showAssignMotherBtn: true,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnassignedChildrenGroup({
    required BuildContext context,
    required FamilyMember father,
    required List<FamilyMember> kids,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF21262D) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'أبناء لم تُحدد أمهم بعد (${kids.length})',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 6),
          for (final kid in kids)
            _buildChildTile(
              context: context,
              kid: kid,
              father: father,
              isDark: isDark,
              showAssignMotherBtn: true,
            ),
        ],
      ),
    );
  }

  Widget _buildChildTile({
    required BuildContext context,
    required FamilyMember kid,
    required FamilyMember father,
    required bool isDark,
    required bool showAssignMotherBtn,
  }) {
    final kidMeta = controller.intel.metaById[kid.id];
    final kidColor = controller.intel.resolveNodeColor(
      kid.id,
      controller.colorMode,
      isDark: isDark,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        tileColor: isDark ? const Color(0xFF1F2522) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: kidColor.withValues(alpha: 0.22)),
        ),
        leading: CircleAvatar(
          radius: 17,
          backgroundColor: kidColor.withValues(alpha: 0.15),
          child: Text(
            kidMeta?.lineageCode ?? '',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: kidColor,
            ),
          ),
        ),
        title: Text(
          kid.displayNameWithTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${kid.gender.childLabel}${kidMeta != null && kidMeta.totalDescendantsCount > 0 ? ' • الذرية: ${kidMeta.totalDescendantsCount}' : ''}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showAssignMotherBtn)
              IconButton(
                tooltip: 'تحديد أو تغيير الأم',
                icon: Icon(
                  Icons.swap_horiz_rounded,
                  size: 19,
                  color: const Color(0xFF9F3A56),
                ),
                onPressed: () =>
                    _showQuickAssignMotherDialog(context, father, kid),
              ),
            const Icon(Icons.chevron_left_rounded),
          ],
        ),
        onTap: () {
          Navigator.pop(context);
          onJumpToMember(kid.id);
        },
      ),
    );
  }

  Future<void> _openAddSpouseSheet(BuildContext context) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddSpouseSheet(
        controller: controller,
        memberId: memberId,
      ),
    );
  }

  Future<void> _showQuickAssignMotherDialog(
    BuildContext context,
    FamilyMember father,
    FamilyMember child,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تحديد أم «${child.name}»'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final sp in father.spouses)
              ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 10,
                  backgroundColor:
                      controller.intel.spouseBadgeColor(father.id, sp.id),
                ),
                title: Text(controller.intel.resolveSpouseName(sp)),
                trailing: child.motherSpouseId == sp.id
                    ? const Icon(Icons.check_rounded, color: Color(0xFF1B4332))
                    : null,
                onTap: () {
                  controller.assignChildMother(
                    childId: child.id,
                    motherSpouseId: sp.id,
                  );
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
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
        Icon(icon, size: 17, color: const Color(0xFF1B4332)),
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
            ? Colors.white.withValues(alpha: 0.06)
            : color.withValues(alpha: 0.08),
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
