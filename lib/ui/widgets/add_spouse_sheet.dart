import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

/// Clean 2-mode sheet to either link a spouse from ANY saved family (same family OR other families!)
/// OR add an external spouse by plain name.
class AddSpouseSheet extends StatefulWidget {
  const AddSpouseSheet({
    super.key,
    required this.controller,
    required this.memberId,
  });

  final FamilyTreeController controller;
  final String memberId;

  @override
  State<AddSpouseSheet> createState() => _AddSpouseSheetState();
}

class _AddSpouseSheetState extends State<AddSpouseSheet> {
  bool _fromSavedFamilies = true;
  String? _filterFamilyId; // null = ALL saved families
  final _searchCtrl = TextEditingController();
  final _externalNameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _searchQuery = '';
  CrossFamilyMemberRef? _selectedCandidate;

  @override
  void initState() {
    super.initState();
    if (_candidates.isEmpty) {
      _fromSavedFamilies = false;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _externalNameCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  FamilyMember? get _member =>
      widget.controller.intel.memberById[widget.memberId];

  List<CrossFamilyMemberRef> get _candidates {
    final me = _member;
    if (me == null) return const [];
    final activeFamId = widget.controller.document.id;

    final alreadyLinkedKeys = <String>{};
    for (final s in me.spouses) {
      if (s.linkedMemberId != null) {
        final fId = s.linkedFamilyId ?? activeFamId;
        alreadyLinkedKeys.add('$fId|${s.linkedMemberId}');
      }
    }

    final preferGender =
        me.gender == Gender.male ? Gender.female : Gender.male;
    final all = widget.controller.searchMembersAcrossAllFamilies(
      _searchQuery,
      filterFamilyId: _filterFamilyId,
      preferGender: preferGender,
      excludeFamilyId: activeFamId,
      excludeMemberId: me.id,
    );

    return all
        .where((c) => !alreadyLinkedKeys.contains('${c.familyId}|${c.member.id}'))
        .toList();
  }

  void _save() {
    final me = _member;
    if (me == null) return;

    if (_fromSavedFamilies) {
      final picked = _selectedCandidate;
      if (picked == null) return;
      final (_, err) = widget.controller.linkSpouseFromFamily(
        memberId: me.id,
        targetFamilyId: picked.familyId,
        targetMemberId: picked.member.id,
        notes: _notesCtrl.text,
      );
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
        return;
      }
      Navigator.pop(context, true);
    } else {
      if (_externalNameCtrl.text.trim().isEmpty) return;
      widget.controller.addSpouse(
        memberId: me.id,
        spouseName: _externalNameCtrl.text,
        notes: _notesCtrl.text,
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final me = _member;
    if (me == null) return const SizedBox.shrink();

    final spouseLabel = me.gender == Gender.male ? 'زوجة' : 'زوج';
    final candidates = _candidates;
    final families = widget.controller.families;
    final rose = const Color(0xFF9F3A56);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181D1B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Icon(Icons.favorite_rounded, color: rose),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تحديد / إضافة $spouseLabel لـ ${me.name}',
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'اختر من أي عائلة محفوظة أو أضف اسماً خارجياً',
                          style: TextStyle(fontSize: 11.5, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('من العوائل المحفوظة'),
                      icon: Icon(Icons.family_restroom_rounded, size: 17),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('اسم خارجي'),
                      icon: Icon(Icons.person_add_alt_1_rounded, size: 17),
                    ),
                  ],
                  selected: {_fromSavedFamilies},
                  onSelectionChanged: (s) =>
                      setState(() => _fromSavedFamilies = s.first),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (_fromSavedFamilies) ...[
              // Family Filter Chips across ALL saved families!
              if (families.length > 1)
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('كل العوائل'),
                          selected: _filterFamilyId == null,
                          onSelected: (_) =>
                              setState(() => _filterFamilyId = null),
                        ),
                      ),
                      for (final fam in families)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              fam.id == widget.controller.document.id
                                  ? '${fam.familyName} (الحالية)'
                                  : fam.familyName,
                            ),
                            selected: _filterFamilyId == fam.id,
                            onSelected: (_) =>
                                setState(() => _filterFamilyId = fam.id),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث باسم الشخص أو اسم العائلة...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: candidates.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'لا يوجد أفراد متاحون للربط — يمكنك إنشاء عائلة أخرى أو اختيار «اسم خارجي».',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                        itemCount: candidates.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (ctx, i) {
                          final c = candidates[i];
                          final isPicked =
                              _selectedCandidate?.familyId == c.familyId &&
                                  _selectedCandidate?.member.id == c.member.id;
                          return _MemberCandidateTile(
                            candidate: c,
                            isPicked: isPicked,
                            accent: rose,
                            onTap: () => setState(() => _selectedCandidate = c),
                          );
                        },
                      ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _externalNameCtrl,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'اسم ال$spouseLabel *',
                    hintText: me.gender == Gender.male
                        ? 'مثال: نورة بنت سعد'
                        : 'مثال: عبدالله بن راشد',
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات (اختياري)',
                  hintText: 'مثال: الزوجة الأولى، رحمها الله...',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (_fromSavedFamilies
                          ? _selectedCandidate != null
                          : _externalNameCtrl.text.trim().isNotEmpty)
                      ? _save
                      : null,
                  style: FilledButton.styleFrom(backgroundColor: rose),
                  icon: Icon(
                    _fromSavedFamilies
                        ? Icons.link_rounded
                        : Icons.favorite_rounded,
                  ),
                  label: Text(
                    _fromSavedFamilies
                        ? (_selectedCandidate != null
                            ? 'ربط «${_selectedCandidate!.member.name}» (${_selectedCandidate!.familyName})'
                            : 'اختر شخصاً من العوائل للربط')
                        : 'إضافة $spouseLabel',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable picker sheet to select a Mother (or any person) from ANY saved family in the workspace.
class PickMemberFromFamiliesSheet extends StatefulWidget {
  const PickMemberFromFamiliesSheet({
    super.key,
    required this.controller,
    required this.title,
    this.subtitle,
    this.preferGender,
    this.excludeFamilyId,
    this.excludeMemberId,
  });

  final FamilyTreeController controller;
  final String title;
  final String? subtitle;
  final Gender? preferGender;
  final String? excludeFamilyId;
  final String? excludeMemberId;

  @override
  State<PickMemberFromFamiliesSheet> createState() =>
      _PickMemberFromFamiliesSheetState();
}

class _PickMemberFromFamiliesSheetState
    extends State<PickMemberFromFamiliesSheet> {
  String? _filterFamilyId;
  String _query = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final families = widget.controller.families;
    final rose = const Color(0xFF9F3A56);
    final candidates = widget.controller.searchMembersAcrossAllFamilies(
      _query,
      filterFamilyId: _filterFamilyId,
      preferGender: widget.preferGender,
      excludeFamilyId: widget.excludeFamilyId,
      excludeMemberId: widget.excludeMemberId,
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181D1B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Icon(Icons.family_restroom_rounded, color: rose),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (widget.subtitle != null)
                          Text(
                            widget.subtitle!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            if (families.length > 1)
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('كل العوائل'),
                        selected: _filterFamilyId == null,
                        onSelected: (_) =>
                            setState(() => _filterFamilyId = null),
                      ),
                    ),
                    for (final fam in families)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(fam.familyName),
                          selected: _filterFamilyId == fam.id,
                          onSelected: (_) =>
                              setState(() => _filterFamilyId = fam.id),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'ابحث بالاسم أو العائلة...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: candidates.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'لا توجد نتائج مطابقة في العوائل المحفوظة.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: candidates.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) {
                        final c = candidates[i];
                        return _MemberCandidateTile(
                          candidate: c,
                          isPicked: false,
                          accent: rose,
                          onTap: () => Navigator.pop(context, c),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberCandidateTile extends StatelessWidget {
  const _MemberCandidateTile({
    required this.candidate,
    required this.isPicked,
    required this.accent,
    required this.onTap,
  });

  final CrossFamilyMemberRef candidate;
  final bool isPicked;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFemale = candidate.member.gender == Gender.female;
    final avatarColor =
        isFemale ? const Color(0xFF9F3A56) : const Color(0xFF1B4332);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isPicked
              ? accent.withValues(alpha: isDark ? 0.22 : 0.08)
              : (isDark ? const Color(0xFF21262D) : const Color(0xFFF5F6F3)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isPicked
                ? accent
                : Colors.grey.withValues(alpha: 0.22),
            width: isPicked ? 1.7 : 1.0,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: avatarColor.withValues(alpha: 0.16),
              child: Text(
                candidate.member.name.isNotEmpty
                    ? candidate.member.name.characters.first
                    : '؟',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: avatarColor,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          candidate.member.displayNameWithTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (candidate.isCurrentFamily
                                  ? const Color(0xFF1B4332)
                                  : const Color(0xFF2563EB))
                              .withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          candidate.isCurrentFamily
                              ? 'نفس العائلة'
                              : candidate.familyName,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: candidate.isCurrentFamily
                                ? const Color(0xFF1B4332)
                                : const Color(0xFF2563EB),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    candidate.fullLineage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isPicked
                  ? Icons.check_circle_rounded
                  : Icons.chevron_left_rounded,
              color: isPicked ? accent : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
