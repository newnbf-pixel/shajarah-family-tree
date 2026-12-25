import 'package:material_ui/material_ui.dart';

import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';
import '../../theme/app_theme.dart';
import 'add_spouse_sheet.dart';

enum MemberEditorMode {
  addChild,
  editExisting,
  promoteNewRoot,
}

class MemberEditorSheet extends StatefulWidget {
  const MemberEditorSheet({
    super.key,
    required this.controller,
    required this.mode,
    this.targetMemberId,
    this.initialMotherSpouseId,
  });

  final FamilyTreeController controller;
  final MemberEditorMode mode;

  /// Parent ID when [mode] == addChild, or existing Member ID when editing.
  final String? targetMemberId;

  /// Optional pre-selected mother spouse ID when adding a child under a specific wife.
  final String? initialMotherSpouseId;

  @override
  State<MemberEditorSheet> createState() => _MemberEditorSheetState();
}

class _MemberEditorSheetState extends State<MemberEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _birthYearCtrl;
  late final TextEditingController _deathYearCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _branchTitleCtrl;

  Gender _gender = Gender.male;
  bool _isDeceased = false;
  bool _isBranchAnchor = false;
  int? _customColorValue;
  String? _motherSpouseId;

  FamilyMember? _existing;
  bool _isPrimaryBranchLevel = false;

  String? get _parentIdForMother {
    if (widget.mode == MemberEditorMode.addChild) return widget.targetMemberId;
    if (widget.mode == MemberEditorMode.editExisting) return _existing?.parentId;
    return null;
  }

  FamilyMember? get _parentMember {
    final pid = _parentIdForMother;
    return pid != null ? widget.controller.intel.memberById[pid] : null;
  }

  @override
  void initState() {
    super.initState();
    if (widget.mode == MemberEditorMode.editExisting &&
        widget.targetMemberId != null) {
      _existing = widget.controller.intel.memberById[widget.targetMemberId!];
      final meta = widget.controller.intel.metaById[widget.targetMemberId!];
      _isPrimaryBranchLevel = meta?.generation == 2;
      _motherSpouseId = _existing?.motherSpouseId;
    } else if (widget.mode == MemberEditorMode.addChild) {
      _isPrimaryBranchLevel =
          widget.targetMemberId == widget.controller.document.rootId;
      _motherSpouseId = widget.initialMotherSpouseId;
      final parent = _parentMember;
      if (_motherSpouseId == null && parent != null && parent.spouses.length == 1) {
        _motherSpouseId = parent.spouses.first.id;
      }
    }

    _nameCtrl = TextEditingController(text: _existing?.name ?? '');
    _titleCtrl = TextEditingController(text: _existing?.title ?? '');
    _birthYearCtrl =
        TextEditingController(text: _existing?.birthYear?.toString() ?? '');
    _deathYearCtrl =
        TextEditingController(text: _existing?.deathYear?.toString() ?? '');
    _cityCtrl = TextEditingController(text: _existing?.city ?? '');
    _phoneCtrl = TextEditingController(text: _existing?.phone ?? '');
    _notesCtrl = TextEditingController(text: _existing?.notes ?? '');
    _branchTitleCtrl =
        TextEditingController(text: _existing?.branchTitle ?? '');

    _gender = _existing?.gender ?? Gender.male;
    _isDeceased = _existing?.isDeceased ??
        (widget.mode == MemberEditorMode.promoteNewRoot);
    _isBranchAnchor =
        _existing?.isBranchAnchor ?? _isPrimaryBranchLevel;
    _customColorValue = _existing?.customColorValue;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _titleCtrl.dispose();
    _birthYearCtrl.dispose();
    _deathYearCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    _branchTitleCtrl.dispose();
    super.dispose();
  }

  String get _headerTitle {
    switch (widget.mode) {
      case MemberEditorMode.addChild:
        final parent = widget.controller.intel.memberById[widget.targetMemberId];
        return 'إضافة ابن/ابنة لـ ${parent?.name ?? ''}';
      case MemberEditorMode.editExisting:
        return 'تعديل بيانات ${_existing?.name ?? ''}';
      case MemberEditorMode.promoteNewRoot:
        return 'إضافة أب أعلى للجد المؤسس';
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final birthYear = int.tryParse(_birthYearCtrl.text.trim());
    final deathYear =
        _isDeceased ? int.tryParse(_deathYearCtrl.text.trim()) : null;

    switch (widget.mode) {
      case MemberEditorMode.addChild:
        widget.controller.addChild(
          parentId: widget.targetMemberId!,
          name: _nameCtrl.text,
          gender: _gender,
          motherSpouseId: _motherSpouseId,
          title: _titleCtrl.text,
          birthYear: birthYear,
          deathYear: deathYear,
          isDeceased: _isDeceased,
          city: _cityCtrl.text,
          phone: _phoneCtrl.text,
          notes: _notesCtrl.text,
          isBranchAnchor: _isPrimaryBranchLevel || _isBranchAnchor,
          branchTitle: _branchTitleCtrl.text,
          customColorValue: _customColorValue,
        );
        break;
      case MemberEditorMode.editExisting:
        if (_existing != null) {
          String? otherParentId;
          String? otherParentFamId;
          final parent = _parentMember;
          if (_motherSpouseId != null && parent != null) {
            for (final sp in parent.spouses) {
              if (sp.id == _motherSpouseId) {
                otherParentId = sp.linkedMemberId;
                otherParentFamId = sp.linkedFamilyId;
                break;
              }
            }
          }
          widget.controller.updateMember(
            _existing!.copyWith(
              name: _nameCtrl.text.trim(),
              gender: _gender,
              motherSpouseId: _motherSpouseId,
              otherParentMemberId: otherParentId,
              otherParentFamilyId: otherParentFamId,
              title: _titleCtrl.text.trim().isEmpty
                  ? null
                  : _titleCtrl.text.trim(),
              birthYear: birthYear,
              deathYear: deathYear,
              isDeceased: _isDeceased,
              city: _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
              phone:
                  _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
              notes:
                  _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
              isBranchAnchor: _isPrimaryBranchLevel || _isBranchAnchor,
              branchTitle: _branchTitleCtrl.text.trim().isEmpty
                  ? null
                  : _branchTitleCtrl.text.trim(),
              customColorValue: _customColorValue,
            ),
          );
        }
        break;
      case MemberEditorMode.promoteNewRoot:
        widget.controller.promoteNewRootAncestor(
          name: _nameCtrl.text,
          gender: _gender,
          title: _titleCtrl.text,
          birthYear: birthYear,
          deathYear: deathYear,
          isDeceased: _isDeceased,
          city: _cityCtrl.text,
          notes: _notesCtrl.text,
        );
        break;
    }

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showBranchCustomization =
        widget.mode != MemberEditorMode.promoteNewRoot &&
            (_existing?.id != widget.controller.document.rootId);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF152226) : const Color(0xFFFAF8F3),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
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
                  Expanded(
                    child: Text(
                      _headerTitle,
                      style: const TextStyle(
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
            Flexible(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                  shrinkWrap: true,
                  children: [
                    // Gender selector
                    SegmentedButton<Gender>(
                      segments: const [
                        ButtonSegment(
                          value: Gender.male,
                          label: Text('ذكر'),
                          icon: Icon(Icons.person_rounded),
                        ),
                        ButtonSegment(
                          value: Gender.female,
                          label: Text('أنثى'),
                          icon: Icon(Icons.person_2_rounded),
                        ),
                      ],
                      selected: {_gender},
                      onSelectionChanged: (set) =>
                          setState(() => _gender = set.first),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _nameCtrl,
                            autofocus: widget.mode != MemberEditorMode.editExisting,
                            decoration: const InputDecoration(
                              labelText: 'الاسم الأول *',
                              hintText: 'مثال: خالد',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'يرجى إدخال الاسم'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _titleCtrl,
                            decoration: const InputDecoration(
                              labelText: 'اللقب / الكنية',
                              hintText: 'الشيخ، د.، أبو...',
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Mother / Spouse selector (especially valuable when father has 2+ wives!)
                    if (_parentMember != null) ...[
                      const SizedBox(height: 12),
                      _buildMotherSelector(context, _parentMember!, isDark),
                    ],

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _birthYearCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'سنة الميلاد',
                              hintText: '1985',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SwitchListTile.adaptive(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            title: const Text(
                              'متوفى',
                              style: TextStyle(fontSize: 13.5),
                            ),
                            value: _isDeceased,
                            onChanged: (v) => setState(() => _isDeceased = v),
                          ),
                        ),
                      ],
                    ),

                    if (_isDeceased) ...[
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _deathYearCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'سنة الوفاة (اختياري)',
                          hintText: '2020',
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'المدينة / الموطن',
                              hintText: 'الرياض',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'رقم الجوال (اختياري)',
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'نبذة أو ملاحظات (اختياري)',
                        hintText: 'السيرة المهنية، المساهمات، الملاحظات...',
                      ),
                    ),

                    // Smart Branch Identity Customization
                    if (showBranchCustomization) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1C2D33)
                              : const Color(0xFFF1ECE0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.palette_rounded,
                                  size: 18,
                                  color: Color(0xFFC6933A),
                                ),
                                const SizedBox(width: 6),
                                const Expanded(
                                  child: Text(
                                    'التمييز الذكي للفرع (فخذ / فرع مستقل)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                if (!_isPrimaryBranchLevel)
                                  Switch.adaptive(
                                    value: _isBranchAnchor,
                                    onChanged: (v) =>
                                        setState(() => _isBranchAnchor = v),
                                  ),
                              ],
                            ),
                            if (_isPrimaryBranchLevel || _isBranchAnchor) ...[
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _branchTitleCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'اسم الفرع / الفخذ المميز',
                                  hintText: 'مثال: فرع آل عبدالله',
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'لون الفرع المميز (يورّث تلقائياً لذريته):',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  // Auto color option
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _customColorValue = null),
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _customColorValue == null
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                              : Colors.grey,
                                          width: _customColorValue == null
                                              ? 2.6
                                              : 1.2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.info_outline_rounded,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                  for (final c in BranchPalette.defaults)
                                    GestureDetector(
                                      onTap: () => setState(
                                        () => _customColorValue = c.toARGB32(),
                                      ),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: c,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color:
                                                _customColorValue == c.toARGB32()
                                                    ? Colors.white
                                                    : Colors.transparent,
                                            width: 2.5,
                                          ),
                                          boxShadow:
                                              _customColorValue == c.toARGB32()
                                                  ? [
                                                      BoxShadow(
                                                        color: c.withValues(
                                                            alpha: 0.6),
                                                        blurRadius: 6,
                                                      ),
                                                    ]
                                                  : null,
                                        ),
                                        child: _customColorValue == c.toARGB32()
                                            ? const Icon(
                                                Icons.check_rounded,
                                                color: Colors.white,
                                                size: 18,
                                              )
                                            : null,
                                      ),
                                    ),
                                ],
                              ),
                            ] else
                              const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: Text(
                                  'يرث تلقائياً لون وهوية فرعه الرئيسي مع تدرج ذكي، أو يمكنك تفعيل المفتاح أعلاه لجعله فرعاً فرعياً مستقلاً بلون خاص.',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(
                        widget.mode == MemberEditorMode.editExisting
                            ? 'حفظ التعديلات'
                            : 'إضافة للشجرة',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMotherSelector(
    BuildContext context,
    FamilyMember parent,
    bool isDark,
  ) {
    final parentSpouses = parent.spouses;
    final secondParentLabel =
        parent.gender == Gender.male ? 'الأم (الزوجة)' : 'الأب (الزوج)';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF21262D) : const Color(0xFFF5F6F3),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: parentSpouses.length > 1
              ? const Color(0xFF9F3A56).withValues(alpha: 0.45)
              : Colors.grey.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.favorite_rounded,
                size: 16,
                color: const Color(0xFF9F3A56),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  parentSpouses.length > 1
                      ? 'تحديد $secondParentLabel (لتعدد الزوجات لدى ${parent.name})'
                      : 'تحديد $secondParentLabel',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: () async {
                  final beforeCount = parent.spouses.length;
                  await showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => AddSpouseSheet(
                      controller: widget.controller,
                      memberId: parent.id,
                    ),
                  );
                  if (!mounted) return;
                  final refreshed = widget.controller.intel.memberById[parent.id];
                  setState(() {
                    if (refreshed != null &&
                        refreshed.spouses.length > beforeCount) {
                      _motherSpouseId = refreshed.spouses.last.id;
                    }
                  });
                },
                icon: const Icon(Icons.family_restroom_rounded, size: 15),
                label: Text(
                  parent.gender == Gender.male
                      ? 'اختيار الأم من العوائل'
                      : 'اختيار الأب من العوائل',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
          if (parentSpouses.isEmpty)
            Text(
              'اضغط «اختيار الأم من العوائل» لاختيار الأم من أي عائلة محفوظة أو إضافة اسمها.',
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            )
          else ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sp in parentSpouses)
                  Builder(
                    builder: (context) {
                      final color = widget.controller.intel
                          .spouseBadgeColor(parent.id, sp.id);
                      final selected = _motherSpouseId == sp.id;
                      final name = widget.controller.intel.resolveSpouseName(sp);
                      final tag = sp.isCrossFamily
                          ? '$name (${sp.linkedFamilyName ?? 'عائلة أخرى'})'
                          : (sp.isFromSameFamily ? '$name (من العائلة)' : name);
                      return ChoiceChip(
                        selected: selected,
                        selectedColor: color,
                        avatar: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: selected ? Colors.white : color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        label: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : null,
                          ),
                        ),
                        onSelected: (v) => setState(
                          () => _motherSpouseId = v ? sp.id : null,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
