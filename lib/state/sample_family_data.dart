import '../models/family_models.dart';

/// Rich, realistic Arabic family tree ("شجرة آل المنصور") demonstrating
/// 4 generations, 3 primary branches, promoted sub-branches, spouses, and lineage codes.
FamilyTreeDocument buildSampleFamilyTree() {
  return const FamilyTreeDocument(
    familyName: 'شجرة آل المنصور',
    subtitle: 'نموذج تفاعلي — يمكنك التعديل أو بدء شجرة جديدة',
    rootId: 'm_root',
    members: [
      // Generation 1 — Root Founder
      FamilyMember(
        id: 'm_root',
        name: 'منصور',
        title: 'الشيخ',
        gender: Gender.male,
        birthYear: 1920,
        deathYear: 1998,
        isDeceased: true,
        city: 'الرياض',
        notes: 'الجد المؤسس لأسرة آل المنصور، عُرف بالكرم وإصلاح ذات البين.',
        spouses: [
          SpouseInfo(id: 'sp_1', name: 'نورة بنت سعد', notes: 'رحمها الله'),
          SpouseInfo(id: 'sp_2', name: 'حصة بنت إبراهيم', notes: 'رحمها الله'),
        ],
        sortOrder: 0,
      ),

      // Generation 2 — Primary Branch 1 (1.1)
      FamilyMember(
        id: 'm_1',
        name: 'عبدالله',
        title: 'أبو خالد',
        gender: Gender.male,
        parentId: 'm_root',
        birthYear: 1945,
        deathYear: 2019,
        isDeceased: true,
        city: 'الرياض',
        isBranchAnchor: true,
        branchTitle: 'فرع آل عبدالله',
        customColorValue: 0xFF0F766E,
        spouses: [
          SpouseInfo(id: 'sp_3', name: 'لطيفة بنت صالح'),
        ],
        notes: 'الابن الأكبر للجد منصور، عمل في التجارة والتعليم.',
        sortOrder: 0,
      ),

      // Generation 2 — Primary Branch 2 (1.2)
      FamilyMember(
        id: 'm_2',
        name: 'محمد',
        title: 'أبو فهد',
        gender: Gender.male,
        parentId: 'm_root',
        birthYear: 1950,
        isDeceased: false,
        city: 'جدة',
        isBranchAnchor: true,
        branchTitle: 'فرع آل محمد',
        customColorValue: 0xFF1D4ED8,
        spouses: [
          SpouseInfo(id: 'sp_4', name: 'منيرة بنت راشد'),
        ],
        notes: 'عميد الأسرة الحالي ومهتم بتوثيق تاريخ العائلة.',
        sortOrder: 1,
      ),

      // Generation 2 — Primary Branch 3 (1.3)
      FamilyMember(
        id: 'm_3',
        name: 'عبدالعزيز',
        title: 'أبو سلطان',
        gender: Gender.male,
        parentId: 'm_root',
        birthYear: 1956,
        isDeceased: false,
        city: 'الدمام',
        isBranchAnchor: true,
        branchTitle: 'فرع آل عبدالعزيز',
        customColorValue: 0xFF9333EA,
        spouses: [
          SpouseInfo(id: 'sp_5', name: 'مها بنت ناصر'),
        ],
        sortOrder: 2,
      ),

      // Generation 2 — Primary Branch 4 (1.4)
      FamilyMember(
        id: 'm_4',
        name: 'سارة',
        title: 'أم فيصل',
        gender: Gender.female,
        parentId: 'm_root',
        birthYear: 1959,
        isDeceased: false,
        city: 'الرياض',
        isBranchAnchor: true,
        branchTitle: 'فرع سارة',
        customColorValue: 0xFFBE185D,
        spouses: [
          SpouseInfo(id: 'sp_6', name: 'سليمان العلي'),
        ],
        sortOrder: 3,
      ),

      // Generation 3 — Children of عبدالله (1.1.x)
      FamilyMember(
        id: 'm_1_1',
        name: 'خالد',
        title: 'م.',
        gender: Gender.male,
        parentId: 'm_1',
        birthYear: 1972,
        city: 'الرياض',
        spouses: [SpouseInfo(id: 'sp_7', name: 'ريم بنت فهد')],
        notes: 'مهندس مدني.',
        sortOrder: 0,
      ),
      FamilyMember(
        id: 'm_1_2',
        name: 'سعد',
        gender: Gender.male,
        parentId: 'm_1',
        birthYear: 1976,
        city: 'الرياض',
        spouses: [SpouseInfo(id: 'sp_8', name: 'أمل بنت حمد')],
        sortOrder: 1,
      ),
      FamilyMember(
        id: 'm_1_3',
        name: 'هند',
        gender: Gender.female,
        parentId: 'm_1',
        birthYear: 1980,
        city: 'الرياض',
        sortOrder: 2,
      ),

      // Generation 4 — Children of خالد (1.1.1.x)
      FamilyMember(
        id: 'm_1_1_1',
        name: 'عمر',
        gender: Gender.male,
        parentId: 'm_1_1',
        birthYear: 2001,
        city: 'الرياض',
        notes: 'طالب علوم حاسب.',
        sortOrder: 0,
      ),
      FamilyMember(
        id: 'm_1_1_2',
        name: 'لمى',
        gender: Gender.female,
        parentId: 'm_1_1',
        birthYear: 2004,
        city: 'الرياض',
        sortOrder: 1,
      ),
      FamilyMember(
        id: 'm_1_1_3',
        name: 'يزيد',
        gender: Gender.male,
        parentId: 'm_1_1',
        birthYear: 2009,
        city: 'الرياض',
        sortOrder: 2,
      ),

      // Generation 4 — Children of سعد (1.1.2.x)
      FamilyMember(
        id: 'm_1_2_1',
        name: 'راكان',
        gender: Gender.male,
        parentId: 'm_1_2',
        birthYear: 2005,
        city: 'الرياض',
        sortOrder: 0,
      ),
      FamilyMember(
        id: 'm_1_2_2',
        name: 'جود',
        gender: Gender.female,
        parentId: 'm_1_2',
        birthYear: 2010,
        city: 'الرياض',
        sortOrder: 1,
      ),

      // Generation 3 — Children of محمد (1.2.x)
      FamilyMember(
        id: 'm_2_1',
        name: 'فهد',
        title: 'د.',
        gender: Gender.male,
        parentId: 'm_2',
        birthYear: 1978,
        city: 'جدة',
        isBranchAnchor: true,
        branchTitle: 'فرع د. فهد (فرعي)',
        customColorValue: 0xFF0369A1,
        spouses: [SpouseInfo(id: 'sp_9', name: 'دانا بنت طارق')],
        notes: 'طبيب استشاري — مثال على تمييز فرع فرعي مستقل بلون خاص.',
        sortOrder: 0,
      ),
      FamilyMember(
        id: 'm_2_2',
        name: 'طارق',
        gender: Gender.male,
        parentId: 'm_2',
        birthYear: 1982,
        city: 'جدة',
        spouses: [SpouseInfo(id: 'sp_10', name: 'عبير بنت حسن')],
        sortOrder: 1,
      ),

      // Generation 4 — Children of فهد (1.2.1.x)
      FamilyMember(
        id: 'm_2_1_1',
        name: 'ماجد',
        gender: Gender.male,
        parentId: 'm_2_1',
        birthYear: 2006,
        city: 'جدة',
        sortOrder: 0,
      ),
      FamilyMember(
        id: 'm_2_1_2',
        name: 'لين',
        gender: Gender.female,
        parentId: 'm_2_1',
        birthYear: 2011,
        city: 'جدة',
        sortOrder: 1,
      ),

      // Generation 4 — Children of طارق (1.2.2.x)
      FamilyMember(
        id: 'm_2_2_1',
        name: 'بدر',
        gender: Gender.male,
        parentId: 'm_2_2',
        birthYear: 2013,
        city: 'جدة',
        sortOrder: 0,
      ),

      // Generation 3 — Children of عبدالعزيز (1.3.x)
      FamilyMember(
        id: 'm_3_1',
        name: 'سلطان',
        gender: Gender.male,
        parentId: 'm_3',
        birthYear: 1984,
        city: 'الدمام',
        spouses: [SpouseInfo(id: 'sp_11', name: 'شهد بنت وليد')],
        sortOrder: 0,
      ),
      FamilyMember(
        id: 'm_3_2',
        name: 'نواف',
        gender: Gender.male,
        parentId: 'm_3',
        birthYear: 1988,
        city: 'الخبر',
        sortOrder: 1,
      ),

      // Generation 4 — Children of سلطان (1.3.1.x)
      FamilyMember(
        id: 'm_3_1_1',
        name: 'تركي',
        gender: Gender.male,
        parentId: 'm_3_1',
        birthYear: 2014,
        city: 'الدمام',
        sortOrder: 0,
      ),

      // Generation 3 — Children of سارة (1.4.x)
      FamilyMember(
        id: 'm_4_1',
        name: 'فيصل',
        gender: Gender.male,
        parentId: 'm_4',
        birthYear: 1986,
        city: 'الرياض',
        sortOrder: 0,
      ),
    ],
  );
}
