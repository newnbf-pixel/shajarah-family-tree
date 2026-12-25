import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

/// Clean 2-mode sheet to either link a spouse from INSIDE the same family tree
/// OR add an external spouse by name.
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
  bool _fromSameFamily = true;
  final _searchCtrl = TextEditingController();
  final _externalNameCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _searchQuery = '';
  String? _selectedMemberId;

  @override
  void initState() {
    super.initState();
    // Default to external mode if there are no other candidates in the family yet.
    if (_candidates.isEmpty) {
      _fromSameFamily = false;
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

  List<FamilyMember> get _candidates {
    final me = _member;
    if (me == null) return const [];
    final alreadyLinkedIds = me.spouses
        .map((s) => s.linkedMemberId)
        .whereType<String>()
        .toSet();

    final others = widget.controller.document.members.where((m) {
      if (m.id == me.id) return false;
      if (alreadyLinkedIds.contains(m.id)) return false;
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final lineage =
            widget.controller.intel.metaById[m.id]?.fullPaternalLineage ?? '';
        if (!m.displayNameWithTitle.toLowerCase().contains(q) &&
            !lineage.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    // Prioritize opposite gender first for faster selection.
    others.sort((a, b) {
      final aOpposite = a.gender != me.gender ? 0 : 1;
      final bOpposite = b.gender != me.gender ? 0 : 1;
      if (aOpposite != bOpposite) return aOpposite.compareTo(bOpposite);
      return a.name.compareTo(b.name);
    });
    return others;
  }

  void _save() {
    final me = _member;
    if (me == null) return;

    if (_fromSameFamily) {
      if (_selectedMemberId == null) return;
      final err = widget.controller.linkIntraFamilySpouses(
        memberAId: me.id,
        memberBId: _selectedMemberId!,
        notes: _notesCtrl.text,
      );
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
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

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF161B22) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Icon(Icons.favorite_rounded, color: Colors.pink.shade400),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'إضافة / ربط $spouseLabel لـ ${me.name}',
                          style: const TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'يمكنك الربط مع فرد من نفس العائلة أو إضافة اسم من خارجها',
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
                      label: Text('من نفس العائلة'),
                      icon: Icon(Icons.link_rounded, size: 17),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('من خارج العائلة'),
                      icon: Icon(Icons.person_add_alt_1_rounded, size: 17),
                    ),
                  ],
                  selected: {_fromSameFamily},
                  onSelectionChanged: (s) =>
                      setState(() => _fromSameFamily = s.first),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_fromSameFamily) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث عن الزوج/ة داخل الشجرة...',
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
                          'لا يوجد أفراد متاحون للربط داخل العائلة حالياً. يمكنك إضافة الفرد للشجرة أولاً أو اختيار «من خارج العائلة».',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        itemCount: candidates.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (ctx, i) {
                          final c = candidates[i];
                          final cMeta = widget.controller.intel.metaById[c.id];
                          final cColor = widget.controller.intel.resolveNodeColor(
                            c.id,
                            widget.controller.colorMode,
                            isDark: isDark,
                          );
                          final isPicked = _selectedMemberId == c.id;
                          return InkWell(
                            onTap: () =>
                                setState(() => _selectedMemberId = c.id),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isPicked
                                    ? Colors.pink.withValues(
                                        alpha: isDark ? 0.22 : 0.08,
                                      )
                                    : (isDark
                                        ? const Color(0xFF21262D)
                                        : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isPicked
                                      ? Colors.pink.shade400
                                      : Colors.grey.withValues(alpha: 0.22),
                                  width: isPicked ? 1.7 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 17,
                                    backgroundColor:
                                        cColor.withValues(alpha: 0.16),
                                    child: Text(
                                      cMeta?.lineageCode ?? '',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: cColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.displayNameWithTitle,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          cMeta?.fullPaternalLineage ?? '',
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
                                        : Icons.radio_button_off_rounded,
                                    color: isPicked
                                        ? Colors.pink.shade400
                                        : Colors.grey,
                                  ),
                                ],
                              ),
                            ),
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
                  hintText: 'مثال: الزوجة الأولى، رحمها الله، تاريخ الزواج...',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (_fromSameFamily
                          ? _selectedMemberId != null
                          : _externalNameCtrl.text.trim().isNotEmpty)
                      ? _save
                      : () {
                          // Re-check external text on tap in case user typed without setState
                          if (!_fromSameFamily &&
                              _externalNameCtrl.text.trim().isNotEmpty) {
                            _save();
                          }
                        },
                  icon: Icon(
                    _fromSameFamily
                        ? Icons.link_rounded
                        : Icons.favorite_rounded,
                  ),
                  label: Text(
                    _fromSameFamily
                        ? 'ربط الزوجين داخل العائلة'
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
