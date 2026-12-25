import 'package:material_ui/material_ui.dart';

import '../../engine/family_linker_engine.dart';
import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

class LinkFamiliesSheet extends StatefulWidget {
  const LinkFamiliesSheet({
    super.key,
    required this.controller,
    this.initialSelectedFamilyIds = const [],
    this.initialStrategy,
    this.initialTargetMemberId,
    this.initialSharedMotherName,
  });

  final FamilyTreeController controller;
  final List<String> initialSelectedFamilyIds;
  final FamilyMergeStrategy? initialStrategy;
  final String? initialTargetMemberId;
  final String? initialSharedMotherName;

  @override
  State<LinkFamiliesSheet> createState() => _LinkFamiliesSheetState();
}

class _LinkFamiliesSheetState extends State<LinkFamiliesSheet> {
  final Set<String> _selectedIds = {};
  late FamilyMergeStrategy _strategy;
  final _unifiedNameCtrl = TextEditingController();
  final _sharedRootCtrl = TextEditingController();
  final Map<String, TextEditingController> _fatherCtrlsByFamId = {};
  String? _targetMemberId;
  bool _keepOriginals = true;

  @override
  void initState() {
    super.initState();
    _selectedIds.addAll(widget.initialSelectedFamilyIds);
    if (_selectedIds.isEmpty && widget.controller.families.length >= 2) {
      _selectedIds.add(widget.controller.families[0].id);
      _selectedIds.add(widget.controller.families[1].id);
    }

    // Initialize father controllers from existing family root paternalFatherName if present
    for (final fam in widget.controller.families) {
      _fatherCtrlsByFamId[fam.id] = TextEditingController(
        text: fam.rootMember?.paternalFatherName ?? '',
      );
    }

    if (widget.initialSharedMotherName != null &&
        widget.initialSharedMotherName!.trim().isNotEmpty) {
      _sharedRootCtrl.text = widget.initialSharedMotherName!.trim();
    } else {
      // Auto-fill shared mother name if selected families share knownMotherName
      final commonMother = _detectedSharedMotherName;
      if (commonMother != null) {
        _sharedRootCtrl.text = commonMother;
      }
    }

    _strategy = widget.initialStrategy ??
        (_allSelectedShareSameRoot
            ? FamilyMergeStrategy.unifySameRoot
            : (_detectedSharedMotherName != null
                ? FamilyMergeStrategy.uniteUnderSharedMother
                : FamilyMergeStrategy.uniteUnderNewAncestor));
    _targetMemberId = widget.initialTargetMemberId;
    _refreshSuggestedName();
  }

  @override
  void dispose() {
    _unifiedNameCtrl.dispose();
    _sharedRootCtrl.dispose();
    for (final c in _fatherCtrlsByFamId.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<FamilyTreeDocument> get _selectedFamilies {
    return widget.controller.families
        .where((f) => _selectedIds.contains(f.id))
        .toList();
  }

  bool get _allSelectedShareSameRoot {
    final selected = _selectedFamilies;
    if (selected.length < 2) return false;
    final firstRoot = selected.first.rootMember;
    if (firstRoot == null) return false;
    final norm = FamilyLinkerEngine.normalizeArabicName(firstRoot.name);
    if (norm.isEmpty) return false;
    return selected.every((f) {
      final r = f.rootMember;
      return r != null && FamilyLinkerEngine.normalizeArabicName(r.name) == norm;
    });
  }

  String? get _detectedSharedMotherName {
    final selected = _selectedFamilies;
    if (selected.length < 2) return null;
    final firstMother = selected.first.rootMember?.knownMotherName;
    if (firstMother == null || firstMother.trim().isEmpty) return null;
    final norm = FamilyLinkerEngine.normalizeArabicName(firstMother);
    if (norm.isEmpty) return null;
    final allMatch = selected.every((f) {
      final m = f.rootMember?.knownMotherName;
      return m != null && FamilyLinkerEngine.normalizeArabicName(m) == norm;
    });
    return allMatch ? firstMother.trim() : null;
  }

  void _refreshSuggestedName() {
    final selected = _selectedFamilies;
    if (selected.isEmpty) return;
    final firstRoot = selected.first.rootMember?.name ?? '';

    if (_strategy == FamilyMergeStrategy.uniteUnderSharedMother) {
      final mName = _sharedRootCtrl.text.trim().isNotEmpty
          ? _sharedRootCtrl.text.trim()
          : (_detectedSharedMotherName ?? '');
      if (mName.isNotEmpty) {
        _unifiedNameCtrl.text = 'شجرة أبناء $mName (إخوة لأم)';
      } else {
        _unifiedNameCtrl.text = 'شجرة الإخوة لأم (${selected.length} عوائل)';
      }
      return;
    }

    if (_allSelectedShareSameRoot && firstRoot.isNotEmpty) {
      _unifiedNameCtrl.text = 'شجرة آل $firstRoot الموحدة';
    } else if (_unifiedNameCtrl.text.trim().isEmpty) {
      _unifiedNameCtrl.text = 'الشجرة الموحدة (${selected.length} عوائل)';
    }

    if (_strategy == FamilyMergeStrategy.attachUnderMember &&
        selected.isNotEmpty) {
      final base = selected.first;
      if (_targetMemberId == null ||
          !base.members.any((m) => m.id == _targetMemberId)) {
        _targetMemberId = base.rootId;
      }
    }
  }

  void _executeMerge() {
    final selected = _selectedFamilies;
    if (selected.length < 2) return;

    if ((_strategy == FamilyMergeStrategy.uniteUnderNewAncestor ||
            _strategy == FamilyMergeStrategy.uniteUnderSharedMother) &&
        _sharedRootCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _strategy == FamilyMergeStrategy.uniteUnderSharedMother
                ? 'يرجى إدخال اسم الأم الجامعة.'
                : 'يرجى إدخال اسم الجد الأعلى الجامع.',
          ),
        ),
      );
      return;
    }

    final fathersMap = <String, String>{};
    if (_strategy == FamilyMergeStrategy.uniteUnderSharedMother) {
      for (final fam in selected) {
        final txt = _fatherCtrlsByFamId[fam.id]?.text.trim() ?? '';
        if (txt.isNotEmpty) {
          fathersMap[fam.id] = txt;
        }
      }
    }

    final merged = widget.controller.linkOrMergeFamilies(
      familyIds: selected.map((f) => f.id).toList(),
      strategy: _strategy,
      unifiedFamilyName: _unifiedNameCtrl.text,
      newSharedRootName: _sharedRootCtrl.text,
      newSharedRootGender:
          _strategy == FamilyMergeStrategy.uniteUnderSharedMother
              ? Gender.female
              : Gender.male,
      targetMemberIdInFirstFamily: _targetMemberId,
      fatherNamesByFamilyId: fathersMap,
      keepOriginalFamilies: _keepOriginals,
    );

    if (merged != null) {
      Navigator.pop(context, merged.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final families = widget.controller.families;
    final selected = _selectedFamilies;
    final totalMembers =
        selected.fold<int>(0, (sum, f) => sum + f.rootLineageCount);
    final sameRoot = _allSelectedShareSameRoot;
    final sharedMotherDetected = _detectedSharedMotherName;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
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
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.link_rounded,
                    color: Color(0xFF1B4332),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ربط ودمج العوائل في شجرة واحدة',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'اختر عائلتين أو أكثر لربطها عبر الجذر، أو عبر أم واحدة (إخوة لأم)',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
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
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  const Text(
                    '1. اختر العوائل المراد ربطها:',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  for (final fam in families)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: CheckboxListTile(
                        value: _selectedIds.contains(fam.id),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedIds.add(fam.id);
                            } else {
                              _selectedIds.remove(fam.id);
                            }
                            if (_allSelectedShareSameRoot) {
                              _strategy = FamilyMergeStrategy.unifySameRoot;
                            } else if (_detectedSharedMotherName != null) {
                              _strategy =
                                  FamilyMergeStrategy.uniteUnderSharedMother;
                              _sharedRootCtrl.text = _detectedSharedMotherName!;
                            }
                            _refreshSuggestedName();
                          });
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: _selectedIds.contains(fam.id)
                                ? const Color(0xFF1B4332)
                                : Colors.grey.withValues(alpha: 0.25),
                          ),
                        ),
                        title: Text(
                          fam.familyName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            'الجذر: ${fam.rootMember?.displayNameWithTitle ?? '-'}',
                            if (fam.rootMember?.knownMotherName != null)
                              'الأم: ${fam.rootMember!.knownMotherName}',
                            '${fam.rootLineageCount} فرد',
                          ].join(' • '),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),

                  if (sameRoot) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B4332).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF1B4332),
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'تطابق في اسم الجذر «${selected.first.rootMember?.name}» — يُنصح بخيار "توحيد الجذر المتشابه".',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (sharedMotherDetected != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.pink.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.favorite_rounded,
                            color: const Color(0xFF9F3A56),
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'أم مشتركة «$sharedMotherDetected» (إخوة لأم) — يُنصح بخيار "ربط عبر أم واحدة جامعة".',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Text(
                    '2. طريقة الربط:',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  _StrategyOptionTile(
                    selected:
                        _strategy == FamilyMergeStrategy.uniteUnderSharedMother,
                    icon: Icons.favorite_rounded,
                    accentColor: const Color(0xFF9F3A56),
                    title: 'ربط عبر أم واحدة جامعة (إخوة لأم — آباء مختلفون)',
                    subtitle:
                        'يربط مؤسسي عائلتين أو أكثر كإخوة من جهة الأم فقط، مع حفظ نسب واسم أب كل عائلة بشكل مستقل.',
                    onTap: () => setState(() {
                      _strategy = FamilyMergeStrategy.uniteUnderSharedMother;
                      if (_sharedRootCtrl.text.trim().isEmpty &&
                          sharedMotherDetected != null) {
                        _sharedRootCtrl.text = sharedMotherDetected;
                      }
                      _refreshSuggestedName();
                    }),
                  ),
                  const SizedBox(height: 8),
                  _StrategyOptionTile(
                    selected: _strategy == FamilyMergeStrategy.unifySameRoot,
                    icon: Icons.merge_type_rounded,
                    title: 'توحيد الجذر المتشابه في جذر واحد',
                    subtitle:
                        'دمج العوائل ذات نفس الجذر وتتحول فروع كل عائلة إلى فروع ملوّنة مميزة تحته.',
                    onTap: () => setState(() {
                      _strategy = FamilyMergeStrategy.unifySameRoot;
                      _refreshSuggestedName();
                    }),
                  ),
                  const SizedBox(height: 8),
                  _StrategyOptionTile(
                    selected:
                        _strategy == FamilyMergeStrategy.uniteUnderNewAncestor,
                    icon: Icons.account_tree_rounded,
                    title: 'ربطها تحت جد أعلى جامع جديد (أب جامع)',
                    subtitle:
                        'إنشاء جد أعلى يجمع العوائل المختارة وتصبح كل عائلة فرعاً رئيسياً مستقلاً.',
                    onTap: () => setState(() {
                      _strategy = FamilyMergeStrategy.uniteUnderNewAncestor;
                      _refreshSuggestedName();
                    }),
                  ),
                  const SizedBox(height: 8),
                  _StrategyOptionTile(
                    selected:
                        _strategy == FamilyMergeStrategy.attachUnderMember,
                    icon: Icons.subdirectory_arrow_left_rounded,
                    title: 'ربطها كفروع تحت فرد محدد في العائلة الأولى',
                    subtitle:
                        'إذا كان جذر العائلة الثانية هو أحد الأبناء أو الأحفاد في العائلة الأولى.',
                    onTap: () => setState(() {
                      _strategy = FamilyMergeStrategy.attachUnderMember;
                      _refreshSuggestedName();
                    }),
                  ),

                  const SizedBox(height: 14),

                  if (_strategy ==
                      FamilyMergeStrategy.uniteUnderSharedMother) ...[
                    TextField(
                      controller: _sharedRootCtrl,
                      onChanged: (_) => _refreshSuggestedName(),
                      decoration: const InputDecoration(
                        labelText: 'اسم الأم الجامعة *',
                        hintText: 'مثال: نورة بنت عبدالله',
                        prefixIcon: Icon(Icons.favorite_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF21262D)
                            : const Color(0xFFF5F6F3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF9F3A56).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'والد مؤسس كل عائلة (اختياري لحفظ نسب كل فرع لأبيه):',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final fam in selected)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TextField(
                                controller: _fatherCtrlsByFamId[fam.id],
                                decoration: InputDecoration(
                                  labelText:
                                      'أب «${fam.rootMember?.name ?? fam.familyName}» (${fam.familyName})',
                                  hintText: 'مثال: سعد / منصور',
                                  isDense: true,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_strategy ==
                      FamilyMergeStrategy.uniteUnderNewAncestor) ...[
                    TextField(
                      controller: _sharedRootCtrl,
                      decoration: const InputDecoration(
                        labelText: 'اسم الجد الأعلى الجامع *',
                        hintText: 'مثال: الشيخ منصور الكبير',
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_strategy == FamilyMergeStrategy.attachUnderMember &&
                      selected.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      initialValue: selected.first.members
                              .any((m) => m.id == _targetMemberId)
                          ? _targetMemberId
                          : selected.first.rootId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText:
                            'نقطة الربط داخل «${selected.first.familyName}»',
                      ),
                      items: selected.first.members
                          .map(
                            (m) => DropdownMenuItem<String>(
                              value: m.id,
                              child: Text(m.displayNameWithTitle),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _targetMemberId = v),
                    ),
                    const SizedBox(height: 12),
                  ],

                  TextField(
                    controller: _unifiedNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الشجرة الموحدة الناتجة',
                      hintText: 'مثال: شجرة أبناء نورة (إخوة لأم)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'الاحتفاظ بنسخ العوائل الأصلية منفصلة أيضاً',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: _keepOriginals,
                    onChanged: (v) => setState(() => _keepOriginals = v),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: selected.length >= 2 ? _executeMerge : null,
                    icon: const Icon(Icons.link_rounded),
                    label: Text(
                      selected.length >= 2
                          ? 'ربط ${selected.length} عوائل ($totalMembers فرد) في شجرة واحدة'
                          : 'اختر عائلتين على الأقل',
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

class _StrategyOptionTile extends StatelessWidget {
  const _StrategyOptionTile({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accentColor = const Color(0xFF1B4332),
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: isDark ? 0.18 : 0.08)
              : (isDark ? const Color(0xFF21262D) : const Color(0xFFF5F6F3)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? accentColor
                : Colors.grey.withValues(alpha: 0.22),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: selected ? accentColor : Colors.grey,
              size: 21,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? accentColor : Colors.grey,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
