import 'package:material_ui/material_ui.dart';

import '../../engine/family_linker_engine.dart';
import '../../models/family_models.dart';
import '../../state/family_tree_controller.dart';

class CreateFamilySheet extends StatefulWidget {
  const CreateFamilySheet({
    super.key,
    required this.controller,
  });

  final FamilyTreeController controller;

  @override
  State<CreateFamilySheet> createState() => _CreateFamilySheetState();
}

class _CreateFamilySheetState extends State<CreateFamilySheet> {
  final _formKey = GlobalKey<FormState>();
  final _familyNameCtrl = TextEditingController();
  final _rootNameCtrl = TextEditingController();
  final _rootTitleCtrl = TextEditingController();
  final _rootFatherCtrl = TextEditingController();
  final _rootMotherCtrl = TextEditingController();
  final _birthYearCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _spouseCtrl = TextEditingController();
  final _childrenCtrl = TextEditingController();

  Gender _gender = Gender.male;
  bool _isDeceased = false;
  String? _matchingExistingFamilyName;
  String? _matchingMotherFamilyName;

  @override
  void dispose() {
    _familyNameCtrl.dispose();
    _rootNameCtrl.dispose();
    _rootTitleCtrl.dispose();
    _rootFatherCtrl.dispose();
    _rootMotherCtrl.dispose();
    _birthYearCtrl.dispose();
    _cityCtrl.dispose();
    _spouseCtrl.dispose();
    _childrenCtrl.dispose();
    super.dispose();
  }

  void _checkRootMatch(String value) {
    final norm = FamilyLinkerEngine.normalizeArabicName(value);
    if (norm.isEmpty) {
      if (_matchingExistingFamilyName != null) {
        setState(() => _matchingExistingFamilyName = null);
      }
      return;
    }

    String? matched;
    for (final fam in widget.controller.families) {
      final root = fam.rootMember;
      if (root != null &&
          FamilyLinkerEngine.normalizeArabicName(root.name) == norm) {
        matched = fam.familyName;
        break;
      }
    }
    if (matched != _matchingExistingFamilyName) {
      setState(() => _matchingExistingFamilyName = matched);
    }
  }

  void _checkMotherMatch(String value) {
    final norm = FamilyLinkerEngine.normalizeArabicName(value);
    if (norm.isEmpty) {
      if (_matchingMotherFamilyName != null) {
        setState(() => _matchingMotherFamilyName = null);
      }
      return;
    }

    String? matched;
    for (final fam in widget.controller.families) {
      final root = fam.rootMember;
      final otherMother = root?.knownMotherName;
      if (otherMother != null &&
          FamilyLinkerEngine.normalizeArabicName(otherMother) == norm) {
        matched = fam.familyName;
        break;
      }
    }
    if (matched != _matchingMotherFamilyName) {
      setState(() => _matchingMotherFamilyName = matched);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final initialKids = _childrenCtrl.text
        .split(RegExp(r'[,،\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final created = widget.controller.createFamily(
      familyName: _familyNameCtrl.text,
      rootName: _rootNameCtrl.text,
      rootTitle: _rootTitleCtrl.text,
      rootFatherName: _rootFatherCtrl.text,
      rootMotherName: _rootMotherCtrl.text,
      rootGender: _gender,
      rootBirthYear: int.tryParse(_birthYearCtrl.text.trim()),
      rootIsDeceased: _isDeceased,
      city: _cityCtrl.text,
      spouseName: _spouseCtrl.text,
      initialChildrenNames: initialKids,
    );

    Navigator.pop(context, created.id);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'إنشاء عائلة جديدة',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'ابدأ بالجذر المؤسس ثم وسّعها تدريجياً إلى شجرة كاملة',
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
              child: Form(
                key: _formKey,
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    TextFormField(
                      controller: _familyNameCtrl,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'اسم العائلة / الشجرة *',
                        hintText: 'مثال: عائلة آل خالد',
                        prefixIcon: Icon(Icons.family_restroom_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'يرجى إدخال اسم العائلة'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _rootNameCtrl,
                            onChanged: _checkRootMatch,
                            decoration: const InputDecoration(
                              labelText: 'اسم الجذر (الجد المؤسس) *',
                              hintText: 'مثال: عبدالله',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'يرجى إدخال اسم الجذر'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _rootTitleCtrl,
                            decoration: const InputDecoration(
                              labelText: 'اللقب',
                              hintText: 'الشيخ، أبو...',
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Real-time Smart Root Match Notification!
                    if (_matchingExistingFamilyName != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B4332).withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF1B4332)
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: Color(0xFF1B4332),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'تشابه ذكي: يوجد عائلة أخرى («$_matchingExistingFamilyName») بنفس اسم الجذر — يمكنك ربطهما في شجرة موحدة من صفحة العوائل!',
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

                    // Optional Father & Mother of Root Founder (enables auto-detecting maternal half-siblings!)
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _rootFatherCtrl,
                            decoration: const InputDecoration(
                              labelText: 'اسم والد الجذر (اختياري)',
                              hintText: 'مثال: سعد',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _rootMotherCtrl,
                            onChanged: _checkMotherMatch,
                            decoration: const InputDecoration(
                              labelText: 'اسم أم الجذر (اختياري)',
                              hintText: 'لربط الإخوة لأم',
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (_matchingMotherFamilyName != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: Colors.pink.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF9F3A56).withValues(alpha: 0.4),
                          ),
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
                                'تشابه أم مشتركة: «$_matchingMotherFamilyName» تشترك في نفس الأم — يمكنك ربطهما كإخوة لأم في شجرة واحدة!',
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

                    const SizedBox(height: 12),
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
                      onSelectionChanged: (s) =>
                          setState(() => _gender = s.first),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _birthYearCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'سنة الميلاد (اختياري)',
                              hintText: '1950',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SwitchListTile.adaptive(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 6),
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
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'المدينة (اختياري)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _spouseCtrl,
                            decoration: const InputDecoration(
                              labelText: 'الزوج / الزوجة (اختياري)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _childrenCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'الأبناء المبدئيون (اختياري)',
                        hintText:
                            'أدخل أسماء الأبناء مفصولة بفاصلة، مثال: خالد، محمد، سعد',
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('إنشاء العائلة والبدء'),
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
}
