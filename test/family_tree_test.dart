import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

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

  testWidgets('ShajarahApp launches cleanly with empty state and zero preloaded data', (tester) async {
    final controller = FamilyTreeController();
    await tester.pumpWidget(ShajarahApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('ابدأ ببناء شجرة عائلتك'), findsOneWidget);
    expect(find.text('إنشاء عائلة جديدة'), findsOneWidget);
    // Verify NO preloaded demo family appears
    expect(find.text('شجرة آل المنصور'), findsNothing);
  });
}
