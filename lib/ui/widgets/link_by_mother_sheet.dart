import 'package:material_ui/material_ui.dart';

import '../../engine/family_linker_engine.dart';
import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

/// Ultra-simple, dedicated, zero-clutter sheet for linking 2+ families via ONE Mother (إخوة لأم).
/// Features a live visual mini-diagram preview, 1 mother-name box, 1-tap family selection cards,
/// and a pinned primary action button so it never gets buried under options.
class LinkByMotherSheet extends StatefulWidget {
  const LinkByMotherSheet({
    super.key,
    required this.controller,
    this.preselectedFamilyIds = const [],
    this.initialMotherName,
  });

  final FamilyTreeController controller;
  final List<String> preselectedFamilyIds;
  final String? initialMotherName;

  @override
  State<LinkByMotherSheet> createState() => _LinkByMotherSheetState();
}

class _LinkByMotherSheetState extends State<LinkByMotherSheet> {
  final _motherCtrl = TextEditingController();
  final _treeNameCtrl = TextEditingController();
  final Set<String> _selectedIds = {};
  final Map<String, TextEditingController> _fatherCtrls = {};
  bool _showFatherOptions = false;
  bool _keepOriginals = true;

  @override
  void initState() {
    super.initState();
    _selectedIds.addAll(widget.preselectedFamilyIds);
    // If only 1 family was preselected (e.g., from a family card), keep it selected so user picks the other(s).
    // If 0 were preselected and there are exactly 2 families, preselect both for 1-tap convenience!
    if (_selectedIds.isEmpty && widget.controller.families.length == 2) {
      _selectedIds.add(widget.controller.families[0].id);
      _selectedIds.add(widget.controller.families[1].id);
    }

    for (final fam in widget.controller.families) {
      _fatherCtrls[fam.id] = TextEditingController(
        text: fam.rootMember?.paternalFatherName ?? '',
      );
    }

    if (widget.initialMotherName != null &&
        widget.initialMotherName!.trim().isNotEmpty) {
      _motherCtrl.text = widget.initialMotherName!.trim();
    } else {
      // Auto-prefill if any selected family already has a female Shared Mother root or knownMotherName
      for (final fam in _selectedFamilies) {
        final r = fam.rootMember;
        if (r == null) continue;
        if (r.gender == Gender.female) {
          _motherCtrl.text = r.name;
          break;
        }
        if (r.knownMotherName != null && r.knownMotherName!.trim().isNotEmpty) {
          _motherCtrl.text = r.knownMotherName!.trim();
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _motherCtrl.dispose();
    _treeNameCtrl.dispose();
    for (final c in _fatherCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<FamilyTreeDocument> get _selectedFamilies => widget.controller.families
      .where((f) => _selectedIds.contains(f.id))
      .toList();

  bool get _canSubmit =>
      _motherCtrl.text.trim().isNotEmpty && _selectedIds.length >= 2;

  void _submit() {
    if (!_canSubmit) return;
    final selected = _selectedFamilies;
    final motherName = _motherCtrl.text.trim();
    final customTreeName = _treeNameCtrl.text.trim().isEmpty
        ? 'شجرة أبناء $motherName (إخوة لأم)'
        : _treeNameCtrl.text.trim();

    final fathersMap = <String, String>{};
    for (final fam in selected) {
      final fTxt = _fatherCtrls[fam.id]?.text.trim() ?? '';
      if (fTxt.isNotEmpty) {
        fathersMap[fam.id] = fTxt;
      }
    }

    final merged = widget.controller.linkOrMergeFamilies(
      familyIds: selected.map((f) => f.id).toList(),
      strategy: FamilyMergeStrategy.uniteUnderSharedMother,
      unifiedFamilyName: customTreeName,
      newSharedRootName: motherName,
      newSharedRootGender: Gender.female,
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
    final motherPreview = _motherCtrl.text.trim().isEmpty
        ? 'اسم الأم الجامعة'
        : _motherCtrl.text.trim();
    final rose = const Color(0xFF9F3A56);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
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

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: rose.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.favorite_rounded, color: rose, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ربط عوائل بأم واحدة (إخوة لأم)',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'خطوتان فقط: اكتب اسم الأم واختر العوائل',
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

            // Scrollable body
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                children: [
                  // Live Visual Diagram Preview!
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: rose.withValues(alpha: isDark ? 0.14 : 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: rose.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: rose,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.favorite_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'الأم الجامعة: $motherPreview',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 2,
                          height: 14,
                          color: rose.withValues(alpha: 0.55),
                        ),
                        if (selected.isEmpty)
                          const Text(
                            'اختر عائلتين أو أكثر من الأسفل ليظهر ربطهما هنا',
                            style: TextStyle(fontSize: 11.5, color: Colors.grey),
                          )
                        else
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final fam in selected)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF1F2522)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: rose.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: Text(
                                    fam.rootMember?.name ?? fam.familyName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Step 1: Mother Name
                  TextField(
                    controller: _motherCtrl,
                    autofocus: _motherCtrl.text.isEmpty,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: '1. اسم الأم المشتركة *',
                      hintText: 'مثال: نورة بنت عبدالله',
                      prefixIcon: Icon(Icons.favorite_rounded, color: rose),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Step 2: Tap Families
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '2. اختر العوائل (عائلتين أو أكثر):',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        'المختار: ${_selectedIds.length}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _selectedIds.length >= 2 ? rose : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  for (final fam in families)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (_selectedIds.contains(fam.id)) {
                              _selectedIds.remove(fam.id);
                            } else {
                              _selectedIds.add(fam.id);
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedIds.contains(fam.id)
                                ? rose.withValues(alpha: isDark ? 0.18 : 0.08)
                                : (isDark
                                    ? const Color(0xFF21262D)
                                    : const Color(0xFFF5F6F3)),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _selectedIds.contains(fam.id)
                                  ? rose
                                  : Colors.grey.withValues(alpha: 0.22),
                              width: _selectedIds.contains(fam.id) ? 1.7 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _selectedIds.contains(fam.id)
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: _selectedIds.contains(fam.id)
                                    ? rose
                                    : Colors.grey,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fam.familyName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'المؤسس: ${fam.rootMember?.displayNameWithTitle ?? '-'} • ${fam.rootLineageCount} فرد',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Optional collapsible customization (Father names + Tree name + Keep originals)
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: () => setState(
                      () => _showFatherOptions = !_showFatherOptions,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            _showFatherOptions
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 20,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'خيارات إضافية (أسماء الآباء واسم الشجرة) — اختياري',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showFatherOptions) ...[
                    const SizedBox(height: 6),
                    for (final fam in selected)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: _fatherCtrls[fam.id],
                          decoration: InputDecoration(
                            labelText:
                                'اسم والد «${fam.rootMember?.name ?? fam.familyName}» (لحفظ النسب)',
                            hintText: 'مثال: سعد / منصور',
                            isDense: true,
                          ),
                        ),
                      ),
                    TextField(
                      controller: _treeNameCtrl,
                      decoration: InputDecoration(
                        labelText: 'اسم الشجرة الموحدة (اختياري)',
                        hintText: 'شجرة أبناء $motherPreview (إخوة لأم)',
                        isDense: true,
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'الاحتفاظ بالعوائل الأصلية منفصلة أيضاً',
                        style: TextStyle(fontSize: 12.5),
                      ),
                      value: _keepOriginals,
                      onChanged: (v) => setState(() => _keepOriginals = v),
                    ),
                  ],
                ],
              ),
            ),

            // Pinned Bottom Primary Action Button (always reachable!)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF181D1B) : Colors.white,
                border: Border(
                  top: BorderSide(
                    color: (isDark ? Colors.white : Colors.black)
                        .withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _canSubmit ? _submit : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: rose,
                    disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
                  ),
                  icon: const Icon(Icons.link_rounded),
                  label: Text(
                    _motherCtrl.text.trim().isEmpty
                        ? 'اكتب اسم الأم المشتركة أولاً'
                        : _selectedIds.length < 2
                            ? 'اختر عائلتين على الأقل للربط'
                            : 'ربط (${_selectedIds.length}) عوائل بالأم «$motherPreview» الآن',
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

/// Super quick 3-field sheet to directly add a maternal half-brother / half-sister (أخ/أخت لأم)
/// to the currently open family's root founder without having to create a separate family first!
class AddMaternalHalfSiblingSheet extends StatefulWidget {
  const AddMaternalHalfSiblingSheet({
    super.key,
    required this.controller,
  });

  final FamilyTreeController controller;

  @override
  State<AddMaternalHalfSiblingSheet> createState() =>
      _AddMaternalHalfSiblingSheetState();
}

class _AddMaternalHalfSiblingSheetState
    extends State<AddMaternalHalfSiblingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _motherCtrl = TextEditingController();
  final _siblingCtrl = TextEditingController();
  final _siblingFatherCtrl = TextEditingController();
  final _currentFatherCtrl = TextEditingController();
  Gender _gender = Gender.male;

  FamilyMember? get _root => widget.controller.document.rootMember;
  bool get _rootIsAlreadyMother => _root?.gender == Gender.female;

  @override
  void initState() {
    super.initState();
    final r = _root;
    if (r != null) {
      if (r.gender == Gender.female) {
        _motherCtrl.text = r.name;
      } else {
        if (r.knownMotherName != null) _motherCtrl.text = r.knownMotherName!;
        if (r.paternalFatherName != null) {
          _currentFatherCtrl.text = r.paternalFatherName!;
        }
      }
    }
  }

  @override
  void dispose() {
    _motherCtrl.dispose();
    _siblingCtrl.dispose();
    _siblingFatherCtrl.dispose();
    _currentFatherCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    widget.controller.addMaternalHalfSiblingToRoot(
      sharedMotherName: _motherCtrl.text,
      siblingName: _siblingCtrl.text,
      siblingGender: _gender,
      siblingFatherName: _siblingFatherCtrl.text,
      currentRootFatherName: _currentFatherCtrl.text,
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rose = const Color(0xFF9F3A56);
    final rootName = _root?.name ?? '';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF181D1B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(Icons.favorite_rounded, color: rose),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _rootIsAlreadyMother
                            ? 'إضافة فرع (أخ لأم) جديد تحت $rootName'
                            : 'إضافة أخ/أخت لأم لـ «$rootName»',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (!_rootIsAlreadyMother) ...[
                  TextFormField(
                    controller: _motherCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الأم المشتركة *',
                      hintText: 'مثال: نورة',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'يرجى إدخال اسم الأم'
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
                SegmentedButton<Gender>(
                  segments: const [
                    ButtonSegment(value: Gender.male, label: Text('أخ لأم')),
                    ButtonSegment(value: Gender.female, label: Text('أخت لأم')),
                  ],
                  selected: {_gender},
                  onSelectionChanged: (s) => setState(() => _gender = s.first),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _siblingCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'اسم الأخ / الأخت لأم *',
                    hintText: 'مثال: فهد',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'يرجى إدخال الاسم'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _siblingFatherCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم والده (أب مختلف — اختياري)',
                    hintText: 'مثال: منصور',
                  ),
                ),
                if (!_rootIsAlreadyMother) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _currentFatherCtrl,
                    decoration: InputDecoration(
                      labelText: 'اسم والد «$rootName» (اختياري لحفظ النسب)',
                      hintText: 'مثال: سعد',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _save,
                  style: FilledButton.styleFrom(backgroundColor: rose),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('إضافة وربط كإخوة لأم'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
