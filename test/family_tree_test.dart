import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

import 'package:shajarah_app/engine/branch_intelligence.dart';
import 'package:shajarah_app/engine/family_linker_engine.dart';
import 'package:shajarah_app/engine/pdf_report_service.dart';
import 'package:shajarah_app/engine/tree_layout_engine.dart';
import 'package:shajarah_app/main.dart';
import 'package:shajarah_app/models/family_models.dart';
import 'package:shajarah_app/state/family_tree_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Clean Empty Start & Multi-Family Organic Growth', () {
    test('starts completely empty with zero preloaded families', () {
      final ctrl = FamilyTreeController();
      expect(ctrl.families, isEmpty);
      expect(ctrl.hasFamilies, isFalse);
      expect(ctrl.hasActiveFamily, isFalse);
    });

    test('creates a new family and expands it downward and upward into a tree', () {
      final ctrl = FamilyTreeController();
      final fam = ctrl.createFamily(
        familyName: 'عائلة آل سالم',
        rootName: 'سالم',
        initialChildrenNames: ['خالد', 'محمد'],
      );
      expect(ctrl.families.length, 1);
      expect(fam.members.length, 3);
      expect(ctrl.intel.branches.length, 2);

      // Expand خالد downwards
      final khalid = ctrl.document.members.firstWhere((m) => m.name == 'خالد');
      final omar = ctrl.addChild(
        parentId: khalid.id,
        name: 'عمر',
        gender: Gender.male,
      );
      expect(ctrl.intel.metaById[omar.id]?.generation, 3);
      expect(ctrl.intel.metaById[omar.id]?.fullPaternalLineage, 'عمر بن خالد بن سالم');

      // Expand upwards above سالم
      final grand = ctrl.promoteNewRootAncestor(
        name: 'عبدالرحمن',
        gender: Gender.male,
      );
      expect(ctrl.document.rootId, grand.id);
      expect(ctrl.intel.metaById[omar.id]?.generation, 4);
      expect(
        ctrl.intel.metaById[omar.id]?.fullPaternalLineage,
        'عمر بن خالد بن سالم بن عبدالرحمن',
      );
    });
  });

  group('Smart Arabic Root-Name Matching & Multi-Family Linking', () {
    test('normalizes Arabic hamza, ta marbuta, and honorific titles accurately', () {
      expect(
        FamilyLinkerEngine.normalizeArabicName('الشيخ إبراهيم'),
        FamilyLinkerEngine.normalizeArabicName('ابراهيم'),
      );
      expect(
        FamilyLinkerEngine.normalizeArabicName('نورة'),
        FamilyLinkerEngine.normalizeArabicName('نوره'),
      );
    });

    test('auto-detects matching roots across 3 families and merges them cleanly', () {
      final ctrl = FamilyTreeController();
      final f1 = ctrl.createFamily(
        familyName: 'فرع آل خالد',
        rootName: 'إبراهيم',
        initialChildrenNames: ['خالد', 'سعد'],
      );
      final f2 = ctrl.createFamily(
        familyName: 'فرع آل فهد',
        rootName: 'الشيخ ابراهيم',
        initialChildrenNames: ['فهد'],
      );
      final f3 = ctrl.createFamily(
        familyName: 'فرع آل ناصر',
        rootName: 'ابراهيم',
        initialChildrenNames: ['ناصر', 'سلمان'],
      );

      // Should auto-detect 1 group with all 3 families matching root "ابراهيم"
      expect(ctrl.rootMatchGroups.length, 1);
      expect(ctrl.rootMatchGroups.first.familyIds.length, 3);

      // Merge all 3 under unified root
      final merged = ctrl.linkOrMergeFamilies(
        familyIds: [f1.id, f2.id, f3.id],
        strategy: FamilyMergeStrategy.unifySameRoot,
        unifiedFamilyName: 'شجرة آل إبراهيم الموحدة',
        keepOriginalFamilies: false,
      );

      expect(merged, isNotNull);
      expect(ctrl.families.length, 1);
      // 1 unified root + 5 children (خالد، سعد، فهد، ناصر، سلمان) = 6 members
      expect(merged!.members.length, 6);
      expect(ctrl.intel.branches.length, 5);
      expect(merged.linkedSourceNames.length, 3);
    });

    test('supports uniting families under a new shared higher ancestor', () {
      final ctrl = FamilyTreeController();
      final f1 = ctrl.createFamily(
        familyName: 'عائلة آل سعد',
        rootName: 'سعد',
        initialChildrenNames: ['علي'],
      );
      final f2 = ctrl.createFamily(
        familyName: 'عائلة آل حمد',
        rootName: 'حمد',
        initialChildrenNames: ['بدر'],
      );

      final united = ctrl.linkOrMergeFamilies(
        familyIds: [f1.id, f2.id],
        strategy: FamilyMergeStrategy.uniteUnderNewAncestor,
        unifiedFamilyName: 'شجرة آل منصور الجامعة',
        newSharedRootName: 'منصور',
        keepOriginalFamilies: true,
      );

      expect(united, isNotNull);
      expect(ctrl.families.length, 3); // 2 originals kept + 1 unified
      // 1 grand root + 2 family roots + 2 children = 5 members
      expect(united!.members.length, 5);
      expect(ctrl.intel.branches.length, 2);
    });

    test('auto-detects cross-family member match and attaches cleanly without duplicating node', () {
      final ctrl = FamilyTreeController();
      final mainFam = ctrl.createFamily(
        familyName: 'الشجرة الكبرى',
        rootName: 'منصور',
        initialChildrenNames: ['عبدالله'],
      );
      final subFam = ctrl.createFamily(
        familyName: 'عائلة عبدالله',
        rootName: 'عبدالله',
        initialChildrenNames: ['فيصل', 'ماجد'],
      );

      expect(ctrl.crossFamilyMatches.length, 1);
      final match = ctrl.crossFamilyMatches.first;
      expect(match.sourceFamilyId, subFam.id);
      expect(match.targetFamilyId, mainFam.id);

      final linked = ctrl.linkOrMergeFamilies(
        familyIds: [mainFam.id, subFam.id],
        strategy: FamilyMergeStrategy.attachUnderMember,
        unifiedFamilyName: 'شجرة منصور الكاملة',
        targetMemberIdInFirstFamily: match.targetMemberId,
        keepOriginalFamilies: false,
      );

      expect(linked, isNotNull);
      // منصور -> عبدالله -> (فيصل، ماجد) = 4 members (عبدالله not duplicated!)
      expect(linked!.members.length, 4);
      final faisal = linked.members.firstWhere((m) => m.name == 'فيصل');
      expect(
        ctrl.intel.metaById[faisal.id]?.fullPaternalLineage,
        'فيصل بن عبدالله بن منصور',
      );
    });
  });

  group('Layout, Kinship & Arabic PDF Export', () {
    test('computes layout without overlaps, kinship, and valid Arabic PDF bytes', () async {
      final ctrl = FamilyTreeController();
      ctrl.createFamily(
        familyName: 'عائلة آل راشد',
        rootName: 'راشد',
        initialChildrenNames: ['أحمد', 'سعود'],
      );
      final ahmad = ctrl.document.members.firstWhere((m) => m.name == 'أحمد');
      final saud = ctrl.document.members.firstWhere((m) => m.name == 'سعود');
      final yousef = ctrl.addChild(
        parentId: ahmad.id,
        name: 'يوسف',
        gender: Gender.male,
      );
      final tariq = ctrl.addChild(
        parentId: saud.id,
        name: 'طارق',
        gender: Gender.male,
      );

      final kinship = ctrl.intel.computeKinship(yousef.id, tariq.id);
      expect(kinship?.relationshipTitle, 'ابن العم/العمة');

      for (final isHorizontal in [false, true]) {
        final layout = TreeLayoutEngine.compute(
          intel: ctrl.intel,
          collapsedNodeIds: const {},
          colorMode: BranchColorMode.byBranch,
          isDark: false,
          isHorizontal: isHorizontal,
        );
        expect(layout.nodes.length, 5);
        final rects = layout.nodes.values.map((n) => n.rect).toList();
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            expect(rects[i].overlaps(rects[j]), isFalse);
          }
        }
      }

      final pdfBytes = await PdfReportService.buildFamilyTreeReportPdf(
        intel: ctrl.intel,
        pageFormat: PdfPageFormat.a4,
      );
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

      final kinshipPdf = await PdfReportService.buildKinshipCertificatePdf(
        intel: ctrl.intel,
        kinship: kinship!,
        pageFormat: PdfPageFormat.a4,
      );
      expect(String.fromCharCodes(kinshipPdf.take(5)), '%PDF-');
    });
  });

  group('Intra-Family Marriage & Multi-Wife Mother Attribution', () {
    test('links spouses inside the same family bi-directionally and distinguishes children by mother', () async {
      final ctrl = FamilyTreeController();
      ctrl.createFamily(
        familyName: 'عائلة آل منصور',
        rootName: 'منصور',
        initialChildrenNames: ['عبدالله', 'محمد'],
      );
      final abdullah =
          ctrl.document.members.firstWhere((m) => m.name == 'عبدالله');
      final mohammed =
          ctrl.document.members.firstWhere((m) => m.name == 'محمد');

      final khalid = ctrl.addChild(
        parentId: abdullah.id,
        name: 'خالد',
        gender: Gender.male,
      );
      final noura = ctrl.addChild(
        parentId: mohammed.id,
        name: 'نورة',
        gender: Gender.female,
      );

      // 1. Link خالد and نورة (cousins inside the same family!) as spouses
      final err = ctrl.linkIntraFamilySpouses(
        memberAId: khalid.id,
        memberBId: noura.id,
        notes: 'الزوجة الأولى',
      );
      expect(err, isNull);
      expect(ctrl.intel.intraFamilyMarriages.length, 1);
      expect(ctrl.intel.areSpouses(khalid.id, noura.id), isTrue);

      // Kinship calculator recognizes both marriage & blood relation
      final kinship = ctrl.intel.computeKinship(khalid.id, noura.id);
      expect(kinship?.relationshipTitle, contains('الزوجة'));
      expect(kinship?.relationshipTitle, contains('ابنة العم'));

      // 2. Add second (external) wife to خالد
      final wife2 = ctrl.addSpouse(
        memberId: khalid.id,
        spouseName: 'حصة بنت سعد',
        notes: 'الزوجة الثانية',
      )!;
      final refreshedKhalid = ctrl.intel.memberById[khalid.id]!;
      final wife1 = refreshedKhalid.spouses
          .firstWhere((s) => s.linkedMemberId == noura.id);

      // 3. Add children attributed to Wife 2 first, then Wife 1, verify smart grouping & mother metadata
      final fahad = ctrl.addChild(
        parentId: khalid.id,
        name: 'فهد',
        gender: Gender.male,
        motherSpouseId: wife2.id,
      );
      final omar = ctrl.addChild(
        parentId: khalid.id,
        name: 'عمر',
        gender: Gender.male,
        motherSpouseId: wife1.id,
      );

      expect(ctrl.intel.metaById[omar.id]?.parentHasMultipleSpouses, isTrue);
      expect(ctrl.intel.metaById[omar.id]?.motherName, 'نورة');
      expect(ctrl.intel.metaById[omar.id]?.motherLinkedMemberId, noura.id);
      expect(ctrl.intel.metaById[fahad.id]?.motherName, 'حصة بنت سعد');
      expect(ctrl.intel.metaById[fahad.id]?.motherLinkedMemberId, isNull);

      // Verify distinct mother badge colors for Wife 1 vs Wife 2
      expect(
        ctrl.intel.metaById[omar.id]?.motherBadgeColor,
        isNot(equals(ctrl.intel.metaById[fahad.id]?.motherBadgeColor)),
      );

      // Verify siblings are grouped logically by mother order (Wife 1's Omar before Wife 2's Fahad)
      final khalidKids = ctrl.intel.childrenByParentId[khalid.id]!;
      expect(khalidKids.first.id, omar.id);
      expect(khalidKids.last.id, fahad.id);

      // Verify linked mother's profile also lists her child Omar!
      final nouraKids = ctrl.intel.childrenWhereMemberIsOtherParent(noura.id);
      expect(nouraKids.map((c) => c.id), contains(omar.id));

      // Verify PDF generation succeeds cleanly with intra-family marriages & multi-wife mother tags
      final pdfBytes = await PdfReportService.buildFamilyTreeReportPdf(
        intel: ctrl.intel,
        pageFormat: PdfPageFormat.a4,
      );
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

      // Verify reciprocal removal cleans both spouses and clears dangling mother link
      ctrl.removeSpouse(memberId: khalid.id, spouseId: wife1.id);
      expect(ctrl.intel.areSpouses(khalid.id, noura.id), isFalse);
      expect(ctrl.intel.intraFamilyMarriages, isEmpty);
    });
  });

  group('Shared Mother / Maternal Half-Sibling Families (إخوة لأم)', () {
    test('auto-detects shared mother across families, merges preserving paternal lineages, and computes exact sibling kinship', () async {
      final ctrl = FamilyTreeController();
      final fam1 = ctrl.createFamily(
        familyName: 'عائلة آل سعد',
        rootName: 'خالد',
        rootFatherName: 'سعد',
        rootMotherName: 'نورة',
        initialChildrenNames: ['عمر'],
      );
      final fam2 = ctrl.createFamily(
        familyName: 'عائلة آل منصور',
        rootName: 'فهد',
        rootFatherName: 'منصور',
        rootMotherName: 'نوره', // spelling variation (ة vs ه) should still match!
        initialChildrenNames: ['ماجد'],
      );

      // Should auto-detect 1 SharedMotherMatchGroup uniting both families!
      expect(ctrl.sharedMotherMatchGroups.length, 1);
      expect(ctrl.sharedMotherMatchGroups.first.familyIds.length, 2);
      expect(ctrl.hasSmartLinkSuggestions, isTrue);

      // Merge under Shared Mother (نورة)
      final unified = ctrl.linkOrMergeFamilies(
        familyIds: [fam1.id, fam2.id],
        strategy: FamilyMergeStrategy.uniteUnderSharedMother,
        unifiedFamilyName: 'شجرة أبناء نورة (إخوة لأم)',
        newSharedRootName: 'نورة',
        fatherNamesByFamilyId: {
          fam1.id: 'سعد',
          fam2.id: 'منصور',
        },
        keepOriginalFamilies: false,
      );

      expect(unified, isNotNull);
      final root = unified!.rootMember!;
      expect(root.gender, Gender.female);
      expect(root.spouses.length, 2); // 2 distinct husbands: سعد & منصور

      final khalid = unified.members.firstWhere((m) => m.name == 'خالد');
      final fahad = unified.members.firstWhere((m) => m.name == 'فهد');
      final omar = unified.members.firstWhere((m) => m.name == 'عمر');
      final majed = unified.members.firstWhere((m) => m.name == 'ماجد');

      // Authentic Arabic paternal lineage MUST attribute to each father, NOT the mother!
      expect(ctrl.intel.metaById[khalid.id]?.fullPaternalLineage, 'خالد بن سعد');
      expect(ctrl.intel.metaById[fahad.id]?.fullPaternalLineage, 'فهد بن منصور');
      expect(ctrl.intel.metaById[omar.id]?.fullPaternalLineage, 'عمر بن خالد بن سعد');
      expect(ctrl.intel.metaById[majed.id]?.fullPaternalLineage, 'ماجد بن فهد بن منصور');

      // Maternal half-branch flags and secondParentPrefix = 'الأب'
      expect(ctrl.intel.metaById[khalid.id]?.isMaternalHalfBranch, isTrue);
      expect(ctrl.intel.metaById[khalid.id]?.secondParentPrefix, 'الأب');
      expect(ctrl.intel.metaById[khalid.id]?.motherName, 'سعد');
      expect(ctrl.intel.metaById[fahad.id]?.motherName, 'منصور');

      // Kinship: خالد <-> فهد MUST be "الأخ لأم" (Maternal Half-Brother)!
      final halfBros = ctrl.intel.computeKinship(khalid.id, fahad.id)!;
      expect(halfBros.relationshipTitle, 'الأخ لأم');
      expect(halfBros.detailedExplanation, contains('الجدة / الأم المشتركة'));

      // Kinship: عمر <-> ماجد MUST be "ابن العم لأم"!
      final maternalCousins = ctrl.intel.computeKinship(omar.id, majed.id)!;
      expect(maternalCousins.relationshipTitle, 'ابن العم لأم');

      // Also verify PDF generation succeeds cleanly for a Shared Mother tree!
      final pdfBytes = await PdfReportService.buildFamilyTreeReportPdf(
        intel: ctrl.intel,
        pageFormat: PdfPageFormat.a4,
      );
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    });

    test('distinguishes paternal half-brothers (أخ لأب) vs full brothers (أخ شقيق)', () {
      final ctrl = FamilyTreeController();
      ctrl.createFamily(familyName: 'آل راشد', rootName: 'راشد');
      final rootId = ctrl.document.rootId;
      final w1 = ctrl.addSpouse(memberId: rootId, spouseName: 'نورة')!;
      final w2 = ctrl.addSpouse(memberId: rootId, spouseName: 'حصة')!;

      final a = ctrl.addChild(parentId: rootId, name: 'أحمد', gender: Gender.male, motherSpouseId: w1.id);
      final b = ctrl.addChild(parentId: rootId, name: 'سعد', gender: Gender.male, motherSpouseId: w1.id);
      final c = ctrl.addChild(parentId: rootId, name: 'بدر', gender: Gender.male, motherSpouseId: w2.id);

      expect(ctrl.intel.computeKinship(a.id, b.id)?.relationshipTitle, 'الأخ الشقيق');
      expect(ctrl.intel.computeKinship(a.id, c.id)?.relationshipTitle, 'الأخ لأب');
    });

    test('linking a 3rd family into an existing Shared-Mother tree absorbs cleanly without duplicating mother', () {
      final ctrl = FamilyTreeController();
      final f1 = ctrl.createFamily(familyName: 'آل سعد', rootName: 'خالد', rootFatherName: 'سعد');
      final f2 = ctrl.createFamily(familyName: 'آل منصور', rootName: 'فهد', rootFatherName: 'منصور');

      final merged12 = ctrl.linkOrMergeFamilies(
        familyIds: [f1.id, f2.id],
        strategy: FamilyMergeStrategy.uniteUnderSharedMother,
        unifiedFamilyName: 'أبناء نورة',
        newSharedRootName: 'نورة',
        keepOriginalFamilies: false,
      )!;

      // Later user creates a 3rd family (سلطان) and links it into the existing "أبناء نورة" tree!
      final f3 = ctrl.createFamily(familyName: 'آل راشد', rootName: 'سلطان', rootFatherName: 'راشد');
      final merged123 = ctrl.linkOrMergeFamilies(
        familyIds: [merged12.id, f3.id],
        strategy: FamilyMergeStrategy.uniteUnderSharedMother,
        unifiedFamilyName: 'أبناء نورة (3 عوائل)',
        newSharedRootName: 'نوره',
        keepOriginalFamilies: false,
      )!;

      // Must have exactly 1 mother root + 3 direct half-brother branches = 4 members!
      expect(merged123.members.length, 4);
      final root = merged123.rootMember!;
      expect(root.gender, Gender.female);
      expect(ctrl.intel.childrenByParentId[root.id]?.length, 3);
      expect(root.spouses.length, 3);
    });

    test('addMaternalHalfSiblingToRoot works both on a male founder and on an existing Shared Mother', () {
      final ctrl = FamilyTreeController();
      ctrl.createFamily(familyName: 'عائلة خالد', rootName: 'خالد', rootFatherName: 'سعد');

      // Add 1st maternal half-brother directly inside the tree
      final fahad = ctrl.addMaternalHalfSiblingToRoot(
        sharedMotherName: 'نورة',
        siblingName: 'فهد',
        siblingFatherName: 'منصور',
        currentRootFatherName: 'سعد',
      );
      expect(ctrl.document.rootMember?.name, 'نورة');
      expect(ctrl.document.rootMember?.gender, Gender.female);
      expect(ctrl.document.members.length, 3);

      // Add 2nd maternal half-sister directly under the now-existing Shared Mother
      final sara = ctrl.addMaternalHalfSiblingToRoot(
        sharedMotherName: 'نورة',
        siblingName: 'سارة',
        siblingGender: Gender.female,
        siblingFatherName: 'علي',
      );
      expect(ctrl.document.members.length, 4);
      expect(ctrl.intel.computeKinship(fahad.id, sara.id)?.relationshipTitle, 'الأخت لأم');
    });
  });

  group('Cross-Family Spouses & Mother Selection (v1.5.0)', () {
    test('links spouses bi-directionally across two separate saved families, assigns cross-family mother, syncs renames, unlinks cleanly, and generates PDF', () async {
      final ctrl = FamilyTreeController();

      // Family 1: عائلة آل العتيبي (خالد -> عمر)
      final fam1 = ctrl.createFamily(
        familyName: 'عائلة آل العتيبي',
        rootName: 'خالد',
      );
      final khalidId = fam1.rootId;
      final omar = ctrl.addChild(
        parentId: khalidId,
        name: 'عمر',
        gender: Gender.male,
      );

      // Family 2: عائلة آل الدوسري (سعد -> نورة)
      final fam2 = ctrl.createFamily(
        familyName: 'عائلة آل الدوسري',
        rootName: 'سعد',
      );
      final noura = ctrl.addChild(
        parentId: fam2.rootId,
        name: 'نورة',
        gender: Gender.female,
      );

      // Switch back to Family 1 and assign نورة (from Family 2) as mother of عمر directly!
      ctrl.selectFamily(fam1.id);
      final assignErr = ctrl.assignChildMotherFromFamily(
        childId: omar.id,
        motherFamilyId: fam2.id,
        motherMemberId: noura.id,
      );
      expect(assignErr, isNull);

      // 1) Verify bidirectional cross-family spouse link on خالد (Fam 1) and نورة (Fam 2)
      final khalidAfter = ctrl.intel.memberById[khalidId]!;
      expect(khalidAfter.spouses.length, 1);
      final spOnKhalid = khalidAfter.spouses.first;
      expect(spOnKhalid.isCrossFamily, isTrue);
      expect(spOnKhalid.isLinkedToMember, isTrue);
      expect(spOnKhalid.linkedMemberId, noura.id);
      expect(spOnKhalid.linkedFamilyId, fam2.id);
      expect(spOnKhalid.linkedFamilyName, 'عائلة آل الدوسري');
      expect(spOnKhalid.name, 'نورة');

      final fam2After = ctrl.familyById(fam2.id)!;
      final nouraAfter = fam2After.members.firstWhere((m) => m.id == noura.id);
      expect(nouraAfter.spouses.length, 1);
      final spOnNoura = nouraAfter.spouses.first;
      expect(spOnNoura.isCrossFamily, isTrue);
      expect(spOnNoura.linkedMemberId, khalidId);
      expect(spOnNoura.linkedFamilyId, fam1.id);
      expect(spOnNoura.linkedFamilyName, 'عائلة آل العتيبي');
      expect(spOnNoura.name, 'خالد');

      // 2) Verify Omar's computed mother metadata points to نورة in Family 2
      final omarAfter = ctrl.intel.memberById[omar.id]!;
      expect(omarAfter.motherSpouseId, spOnKhalid.id);
      final omarMeta = ctrl.intel.metaById[omar.id]!;
      expect(omarMeta.motherName, 'نورة');
      expect(omarMeta.motherLinkedMemberId, noura.id);
      expect(omarMeta.motherLinkedFamilyId, fam2.id);
      expect(omarMeta.motherLinkedFamilyName, 'عائلة آل الدوسري');

      // 3) Verify cross-family children lookup from Family 2 (نورة's perspective) finds عمر in Family 1
      final crossKids = ctrl.crossFamilyChildrenOf(fam2.id, noura.id);
      expect(crossKids.length, 1);
      expect(crossKids.first.member.id, omar.id);
      expect(crossKids.first.familyId, fam1.id);
      expect(crossKids.first.familyName, 'عائلة آل العتيبي');

      // 4) Verify cross-family marriage does NOT create bogus local intraFamilyMarriages
      expect(ctrl.intel.intraFamilyMarriages, isEmpty);

      // 5) Verify PDF report builds cleanly with cross-family spouse & mother metadata
      final pdfBytes = await PdfReportService.buildFamilyTreeReportPdf(
        intel: ctrl.intel,
        pageFormat: PdfPageFormat.a4,
      );
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

      // 6) Verify renaming نورة in Family 2 syncs her cached spouse name inside Family 1
      ctrl.selectFamily(fam2.id);
      ctrl.updateMember(nouraAfter.copyWith(name: 'نورة أم عمر'));
      ctrl.selectFamily(fam1.id);
      expect(ctrl.intel.memberById[khalidId]!.spouses.first.name, 'نورة أم عمر');
      expect(ctrl.intel.metaById[omar.id]!.motherName, 'نورة أم عمر');

      // 7) Verify searchMembersAcrossAllFamilies finds members from both families
      final searchRes = ctrl.searchMembersAcrossAllFamilies(
        'نورة',
        preferGender: Gender.female,
      );
      expect(searchRes.any((r) => r.familyId == fam2.id && r.member.id == noura.id), isTrue);

      // 8) Verify removing the spouse in Family 1 removes reciprocal link in Family 2 AND clears Omar's mother
      ctrl.removeSpouse(memberId: khalidId, spouseId: spOnKhalid.id);
      expect(ctrl.intel.memberById[khalidId]!.spouses, isEmpty);
      expect(ctrl.intel.memberById[omar.id]!.motherSpouseId, isNull);
      expect(ctrl.intel.memberById[omar.id]!.otherParentFamilyId, isNull);
      final nouraFinal = ctrl.familyById(fam2.id)!.members.firstWhere((m) => m.id == noura.id);
      expect(nouraFinal.spouses, isEmpty);
      expect(ctrl.crossFamilyChildrenOf(fam2.id, noura.id), isEmpty);
    });
  });

  group('Settings, Hide-Tree Mode, Colors & Notifications (v1.7.0)', () {
    test('AppSettings serializes cleanly, disables visual tree completely when turned off, and filters notifications', () {
      final ctrl = FamilyTreeController();
      // Create two families with matching root name to trigger a root match notification
      ctrl.createFamily(familyName: 'عائلة 1', rootName: 'عبدالله');
      ctrl.createFamily(familyName: 'عائلة 2', rootName: 'عبدالله');
      expect(ctrl.hasSmartLinkSuggestions, isTrue);

      // Disable root match notifications -> smart link suggestion badge disappears
      ctrl.updateSettings(
        ctrl.settings.copyWith(
          showVisualTree: false,
          accentPreset: AppAccentPreset.navy,
          colorMode: BranchColorMode.monochrome,
          displayDensity: DisplayDensity.spacious,
          notifyRootMatches: false,
        ),
      );
      expect(ctrl.viewMode, TreeViewMode.outlineList);
      expect(ctrl.hasSmartLinkSuggestions, isFalse);
      expect(
        ctrl.intel.resolveNodeColor(
          ctrl.document.rootId,
          BranchColorMode.monochrome,
          isDark: false,
          monochromeColor: ctrl.activeAccentColor(false),
        ),
        AppAccentPreset.navy.lightPrimary,
      );

      // Verify JSON round-trip preserves all settings fields
      final roundTrip = AppSettings.fromJson(ctrl.settings.toJson());
      expect(roundTrip.showVisualTree, isFalse);
      expect(roundTrip.accentPreset, AppAccentPreset.navy);
      expect(roundTrip.colorMode, BranchColorMode.monochrome);
      expect(roundTrip.displayDensity, DisplayDensity.spacious);
      expect(roundTrip.notifyRootMatches, isFalse);

      // Reset restores defaults cleanly
      ctrl.resetSettings();
      expect(ctrl.settings.showVisualTree, isTrue);
      expect(ctrl.settings.accentPreset, AppAccentPreset.forest);
      expect(ctrl.settings.notifyRootMatches, isTrue);
    });
  });

  group('Detailed Family Statistics (v1.9.0)', () {
    test('computes similar names (with Arabic normalization), grandchildren & grandparents (paternal + maternal), sons & daughters, intra-family marriages, and PDF', () async {
      final ctrl = FamilyTreeController();
      // Family 1: الجد المؤسس = عبد الله (root)
      final fam = ctrl.createFamily(
        familyName: 'عائلة آل عبد الله',
        rootName: 'عبد الله',
      );
      final rootId = fam.rootId;

      // Gen 2: خالد (ذكر), سارة (أنثى)
      final khalid = ctrl.addChild(parentId: rootId, name: 'خالد', gender: Gender.male);
      final sara = ctrl.addChild(parentId: rootId, name: 'سارة', gender: Gender.female);

      // Gen 3 under خالد: أحمد (ذكر), فاطمة (أنثى)
      final ahmad1 = ctrl.addChild(parentId: khalid.id, name: 'أحمد', gender: Gender.male);
      final fatima1 = ctrl.addChild(parentId: khalid.id, name: 'فاطمة', gender: Gender.female);

      // Gen 3 under سارة: احمد (normalized match with أحمد!), فاطمه (normalized match with فاطمة!)
      final ahmad2 = ctrl.addChild(parentId: sara.id, name: 'احمد', gender: Gender.male);
      final fatima2 = ctrl.addChild(parentId: sara.id, name: 'فاطمه', gender: Gender.female);

      // Intra-family marriage: أحمد (بن خالد) marries فاطمه (بنت سارة) — cousins!
      final linkErr = ctrl.linkIntraFamilySpouses(
        memberAId: ahmad1.id,
        memberBId: fatima2.id,
      );
      expect(linkErr, isNull);

      // Gen 4 children of this intra-family couple: عبدالله (son) + هدى (daughter) + ريم (daughter)
      final ahmad1SpouseId = ctrl.intel.memberById[ahmad1.id]!.spouses.first.id;
      final baby = ctrl.addChild(
        parentId: ahmad1.id,
        name: 'عبدالله',
        gender: Gender.male,
        motherSpouseId: ahmad1SpouseId,
      );
      ctrl.addChild(
        parentId: ahmad1.id,
        name: 'هدى',
        gender: Gender.female,
        motherSpouseId: ahmad1SpouseId,
      );
      ctrl.addChild(
        parentId: ahmad1.id,
        name: 'ريم',
        gender: Gender.female,
        motherSpouseId: ahmad1SpouseId,
      );

      // Also add 1 external spouse on خالد
      ctrl.addSpouse(memberId: khalid.id, spouseName: 'منيرة');

      final stats = ctrl.intel.computeStatistics(allFamilies: ctrl.families);

      // 1) Similar names: عبد الله/عبدالله (2), أحمد/احمد (2), فاطمة/فاطمه (2)
      expect(stats.similarNameGroups.length, 3);
      expect(stats.totalRepeatedNameMembers, 6);
      expect(stats.similarNameGroups.every((g) => g.count == 2), isTrue);

      // 2) Sons & daughters (excluding root):
      // خالد(M), سارة(F), أحمد(M), فاطمة(F), احمد(M), فاطمه(F), عبدالله(M), هدى(F), ريم(F) => 4 sons, 5 daughters
      expect(stats.sonsCount, 4);
      expect(stats.daughtersCount, 5);
      expect(stats.maleCount, 5); // includes root
      expect(stats.femaleCount, 5);
      expect(stats.childrenByParent.length, 4); // root, khalid, sara, ahmad1

      // 3) Grandchildren & their grandparents:
      // Gen 3 (4 kids -> grandparent is root) + Gen 4 (3 kids: paternal GP = خالد, maternal GP = سارة!) => 7 grandchildren total!
      expect(stats.totalGrandchildren, 7);
      final babyRecord = stats.grandchildRecords.firstWhere((r) => r.grandchild.id == baby.id);
      expect(babyRecord.paternalGrandparent?.id, khalid.id);
      expect(babyRecord.maternalGrandparent?.id, sara.id);

      // Grandparent summaries: root has 4, khalid has 3, sara has 3
      final rootGpSummary = stats.grandparentSummaries.firstWhere((g) => g.grandparent.id == rootId);
      expect(rootGpSummary.totalGrandchildren, 4);
      expect(rootGpSummary.maleGrandchildrenCount, 2);
      expect(rootGpSummary.femaleGrandchildrenCount, 2);

      // 4) Intra-family marriages: 1 couple (أحمد ⇄ فاطمه) with 1 son (عبدالله) and 2 daughters (هدى، ريم)
      expect(stats.intraFamilyMarriagesCount, 1);
      expect(stats.intraFamilyHusbandsCount, 1);
      expect(stats.intraFamilyWivesCount, 1);
      expect(stats.intraFamilyUniqueMembersCount, 2);
      expect(stats.intraFamilySonsCount, 1);
      expect(stats.intraFamilyDaughtersCount, 2);
      expect(stats.externalMarriagesCount, 1);
      final marRec = stats.intraFamilyMarriageRecords.first;
      expect(marRec.memberA.id, ahmad1.id);
      expect(marRec.memberB.id, fatima2.id);
      expect(marRec.sonsCount, 1);
      expect(marRec.daughtersCount, 2);
      expect(marRec.childrenCount, 3);
      expect(marRec.kinshipTitle, isNotNull);
      expect(marRec.kinshipTitle, contains('العمة'));

      // Verify silence of unused local variables
      expect(fatima1.name, 'فاطمة');
      expect(ahmad2.name, 'احمد');

      // 5) Verify PDF report with all 4 detailed statistics tables renders cleanly!
      final pdfBytes = await PdfReportService.buildFamilyTreeReportPdf(
        intel: ctrl.intel,
        pageFormat: PdfPageFormat.a4,
        allFamilies: ctrl.families,
      );
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    });

    test('counts ONLY members tracing back to the founding root — external wives, cross-family wives, and unattached nodes are strictly excluded', () {
      final ctrl = FamilyTreeController();
      final fam1 = ctrl.createFamily(
        familyName: 'عائلة آل سعود',
        rootName: 'سعود',
        spouseName: 'هيا', // External wife on root
      );
      final khalid = ctrl.addChild(
        parentId: fam1.rootId,
        name: 'خالد',
        gender: Gender.male,
      );
      // Add 2 external wives by name to خالد
      ctrl.addSpouse(memberId: khalid.id, spouseName: 'نورة');
      ctrl.addSpouse(memberId: khalid.id, spouseName: 'حصة');

      // Create another saved family and link a wife from it to خالد
      final fam2 = ctrl.createFamily(
        familyName: 'عائلة آل منصور',
        rootName: 'منصور',
      );
      final latifa = ctrl.addChild(
        parentId: fam2.rootId,
        name: 'لطيفة',
        gender: Gender.female,
      );

      ctrl.selectFamily(fam1.id);
      ctrl.linkSpouseFromFamily(
        memberId: khalid.id,
        targetFamilyId: fam2.id,
        targetMemberId: latifa.id,
      );

      // Even if a disconnected/unattached node exists in document.members, it MUST NOT be counted!
      final docWithOrphan = ctrl.document.copyWith(
        members: [
          ...ctrl.document.members,
          const FamilyMember(
            id: 'orphan_external_wife',
            name: 'نورة',
            gender: Gender.female,
            parentId: null,
          ),
        ],
      );
      final intelWithOrphan = BranchIntelligence(document: docWithOrphan);
      final stats = intelWithOrphan.computeStatistics(allFamilies: ctrl.families);

      // Only سعود (root) + خالد (son) = 2 root-lineage members!
      // The 4 external/cross-family wives + 1 orphan node MUST NOT be counted in totalMembers or femaleCount!
      expect(docWithOrphan.rootLineageCount, 2);
      expect(intelWithOrphan.rootLineageMembers.length, 2);
      expect(stats.totalMembers, 2);
      expect(stats.maleCount, 2);
      expect(stats.femaleCount, 0);
      expect(stats.sonsCount, 1);
      expect(stats.daughtersCount, 0);
      expect(stats.similarNameGroups, isEmpty);
      expect(stats.externalMarriagesCount, 4); // هيا + نورة + حصة + لطيفة
      expect(stats.intraFamilyMarriagesCount, 0);
      expect(stats.totalGrandchildren, 0); // خالد is Gen 2, NOT a grandchild of fam1's root!
    });
  });

  testWidgets('ShajarahApp launches cleanly and opens the full Settings screen', (tester) async {
    final controller = FamilyTreeController();
    await tester.pumpWidget(ShajarahApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('ابدأ ببناء شجرة عائلتك'), findsOneWidget);
    expect(find.text('إنشاء عائلة جديدة'), findsOneWidget);
    expect(find.text('شجرة آل المنصور'), findsNothing);

    // Navigate to the new Settings tab via bottom NavigationBar
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();

    expect(find.text('التحكم بالظهور والعرض'), findsOneWidget);
    expect(find.text('إظهار الرسم الشجري التفاعلي'), findsOneWidget);
  });
}
